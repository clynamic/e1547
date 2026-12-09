import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:e1547/client/client.dart';
import 'package:flutter_test/flutter_test.dart';

class _EngineAdapter implements HttpClientAdapter {
  int running = 0;
  bool closed = false;
  bool streamed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    running++;
    final Future<void> aborted = cancelFuture ?? Completer<void>().future;
    if (!streamed) {
      await aborted;
      running--;
      throw Exception('aborted');
    }
    bool done = false;
    void finish() {
      if (done) return;
      done = true;
      running--;
    }

    final StreamController<Uint8List> body = StreamController(onCancel: finish);
    unawaited(
      aborted.whenComplete(() {
        if (done) return;
        finish();
        body.addError(Exception('aborted'));
        body.close();
      }),
    );
    return ResponseBody(body.stream, 200);
  }

  @override
  void close({bool force = false}) {
    if (running > 0) {
      throw StateError('Cannot shutdown with running requests.');
    }
    closed = true;
  }
}

void main() {
  late _EngineAdapter engine;
  late Dio dio;

  setUp(() {
    engine = _EngineAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..httpClientAdapter = DrainingAdapter(engine);
  });

  test('closing with no running requests closes the engine', () {
    dio.close();

    expect(engine.closed, isTrue);
  });

  test(
    'closing cancels a running request and then closes the engine',
    () async {
      final Future<Response<dynamic>> request = dio.get<dynamic>('/posts.json');
      await Future<void>.delayed(Duration.zero);

      dio.close();

      await expectLater(
        request,
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      expect(engine.closed, isTrue);
    },
  );

  test('closing cancels a streamed body and then closes the engine', () async {
    engine.streamed = true;
    final Response<ResponseBody> response = await dio.get<ResponseBody>(
      '/data/file.png',
      options: Options(responseType: ResponseType.stream),
    );

    dio.close();
    expect(engine.closed, isFalse);

    await expectLater(
      response.data!.stream.drain<void>(),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    expect(engine.closed, isTrue);
  });

  test('cancelling a streamed body lets a pending close finish', () async {
    engine.streamed = true;
    final Response<ResponseBody> response = await dio.get<ResponseBody>(
      '/data/file.png',
      options: Options(responseType: ResponseType.stream),
    );
    final StreamSubscription<Uint8List> body = response.data!.stream.listen(
      (_) {},
      onError: (_) {},
    );

    dio.close();
    await body.cancel();
    await Future<void>.delayed(Duration.zero);

    expect(engine.closed, isTrue);
  });
}
