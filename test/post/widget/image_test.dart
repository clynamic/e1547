import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:e1547/post/post.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../_support/images.dart';
import '../../_support/posts.dart';

void main() {
  Future<Uint8List> pngOf(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        Canvas(recorder).drawRect(
          const Rect.fromLTWH(0, 0, 4, 4),
          Paint()..color = const Color(0xFFFF0000),
        );
        final ui.Image image = await recorder.endRecording().toImage(4, 4);
        final ByteData? data = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        return data!.buffer.asUint8List();
      }))!;

  testWidgets('a post image under a page is drawn at once by a hero flight '
      'back after the app was hidden through memory pressure', (tester) async {
    final Uint8List png = await pngOf(tester);
    const String url = 'http://example.invalid/post.png';
    final ServedImageCacheManager images = ServedImageCacheManager(png);
    final ValueNotifier<bool> hidden = ValueNotifier(false);
    addTearDown(hidden.dispose);
    final GlobalKey<NavigatorState> navigator = GlobalKey();

    await tester.pumpWidget(
      Provider<BaseCacheManager>.value(
        value: images,
        child: MaterialApp(
          navigatorKey: navigator,
          builder: (context, child) => ValueListenableBuilder<bool>(
            valueListenable: hidden,
            builder: (context, hidden, _) => Visibility(
              visible: !hidden,
              maintainState: true,
              child: child!,
            ),
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox.square(
                dimension: 100,
                child: Hero(
                  tag: 'post',
                  child: RawPostImageWidget(
                    post: samplePost(file: url, preview: url),
                    size: PostImageSize.preview,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        CachedNetworkImageProvider(url, cacheManager: images),
        tester.element(find.byType(RawPostImageWidget)),
      ),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: Center(
            child: SizedBox.square(
              dimension: 300,
              child: Hero(tag: 'post', child: Image.memory(png)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    hidden.value = true;
    await tester.pump();
    tester.binding.handleMemoryPressure();
    hidden.value = false;
    await tester.pump();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    final RawImage flight = tester.widget<RawImage>(
      find
          .descendant(
            of: find.byType(RawPostImageWidget),
            matching: find.byType(RawImage),
          )
          .first,
    );
    expect(flight.image, isNotNull);
    await tester.pumpAndSettle();
  });

  testWidgets('shows no image for a post without files', (tester) async {
    await tester.pumpWidget(
      Provider<BaseCacheManager>.value(
        value: ServedImageCacheManager(Uint8List(0)),
        child: MaterialApp(
          home: PostImageWidget(post: samplePost(), size: PostImageSize.sample),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(CachedNetworkImage), findsNothing);
  });

  testWidgets('releases the image of a post whose files are removed', (
    tester,
  ) async {
    const String url = 'http://example.invalid/post.png';
    final ServedImageCacheManager images = ServedImageCacheManager(
      await pngOf(tester),
    );
    Future<void> show(Post post) async {
      await tester.pumpWidget(
        Provider<BaseCacheManager>.value(
          value: images,
          child: MaterialApp(
            home: RawPostImageWidget(post: post, size: PostImageSize.file),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    await show(samplePost(file: url));
    expect(imageCache.liveImageCount, greaterThan(0));

    await show(samplePost());

    expect(imageCache.liveImageCount, 0);
  });

  testWidgets('a fast fling starts no downloads for the tiles it passes', (
    tester,
  ) async {
    final RecordingImageCacheManager images = RecordingImageCacheManager();
    await tester.pumpWidget(
      Provider<BaseCacheManager>.value(
        value: images,
        child: MaterialApp(
          home: Scaffold(
            body: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
              ),
              itemCount: 500,
              itemBuilder: (context, index) => RawPostImageWidget(
                post: samplePost(
                  file: 'http://example.invalid/$index.png',
                  preview: 'http://example.invalid/$index.png',
                ),
                size: PostImageSize.preview,
              ),
            ),
          ),
        ),
      ),
    );
    final Set<String> visible = {...images.requested};

    await tester.fling(find.byType(GridView), const Offset(0, -200), 8000);
    for (int frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(images.requested, visible);
  });
}
