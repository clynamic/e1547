import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class DrainingAdapter implements HttpClientAdapter {
  DrainingAdapter(this.adapter);

  final HttpClientAdapter adapter;
  final Completer<void> _closing = Completer<void>();
  bool _closed = false;
  int _running = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    _running++;
    final ResponseBody body;
    try {
      body = await adapter.fetch(
        options,
        requestStream,
        Future.any([?cancelFuture, _closing.future]),
      );
    } catch (_) {
      _end();
      if (_closing.isCompleted) throw _cancelled(options);
      rethrow;
    }
    body.stream = _tracked(body.stream, options);
    return body;
  }

  Stream<Uint8List> _tracked(Stream<Uint8List> stream, RequestOptions options) {
    bool ended = false;
    void end() {
      if (ended) return;
      ended = true;
      _end();
    }

    late final StreamSubscription<Uint8List> subscription;
    late final StreamController<Uint8List> controller;
    controller = StreamController<Uint8List>(
      onListen: () => subscription = stream.listen(
        controller.add,
        onError: (Object error, StackTrace stackTrace) => controller.addError(
          _closing.isCompleted ? _cancelled(options) : error,
          stackTrace,
        ),
        onDone: () {
          end();
          controller.close();
        },
      ),
      onPause: () => subscription.pause(),
      onResume: () => subscription.resume(),
      onCancel: () => subscription.cancel().whenComplete(end),
    );
    return controller.stream;
  }

  DioException _cancelled(RequestOptions options) =>
      DioException.requestCancelled(requestOptions: options, reason: 'closed');

  void _end() {
    _running--;
    if (_running == 0 && _closing.isCompleted) _closeAdapter();
  }

  void _closeAdapter() {
    if (_closed) return;
    _closed = true;
    adapter.close();
  }

  @override
  void close({bool force = false}) {
    if (!_closing.isCompleted) _closing.complete();
    if (_running == 0) _closeAdapter();
  }
}
