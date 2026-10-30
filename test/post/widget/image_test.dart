import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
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

  group('PostImageArea', () {
    late TestEnvironment env;

    setUpAll(initializeTestApp);

    tearDown(() {
      imageCache
        ..clear()
        ..clearLiveImages();
      return env.dispose();
    });

    Future<void> start(
      WidgetTester tester, {
      bool signedIn = true,
      List<String> denylist = const [],
    }) => tester.runAsync(
      () async => env = await TestEnvironment.start(
        signedIn: signedIn,
        denylist: denylist,
      ),
    );

    Future<void> show(
      WidgetTester tester,
      List<Post> posts, {
      BaseCacheManager images = const NoImageCacheManager(),
      PostFilter? filter,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await tester.pumpWidget(
          env.app(
            ChangeNotifierProvider<PostFilter>.value(
              value: filter ?? PostFilter(env.client),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final Post post in posts) PostImageArea(post: post),
                    ],
                  ),
                ),
              ),
            ),
            providers: [Provider<BaseCacheManager>.value(value: images)],
          ),
        );
        await Future<void>.delayed(imageLoadPatience * 2);
      });
      await env.settle(tester, animating: true);
    }

    Post imagePost({int id = 1, int width = 100, int height = 100}) =>
        samplePost(
          id: id,
          width: width,
          height: height,
          file: 'http://example.invalid/$id.jpg',
        );

    displayTest(
      'the image area takes the image height, at least 40% of the screen',
      (tester) async {
        await start(tester);
        await show(tester, [
          imagePost(width: 390, height: 552),
          imagePost(id: 2, width: 390, height: 195),
          imagePost(id: 3, height: 400),
        ]);

        expect(
          tester
              .widgetList(find.byType(PostImageArea))
              .map((e) => tester.getSize(find.byWidget(e)).height),
          [552, closeTo(844 * 0.4, 0.01), 1560],
        );
      },
    );

    displayTest('a loading image draws its progress along its top', (
      tester,
    ) async {
      await start(tester);
      await show(tester, [
        imagePost(),
      ], images: const PendingImageCacheManager(downloaded: 40));

      final Finder line = find.descendant(
        of: find.byType(PostImageArea),
        matching: find.byType(LinearProgressIndicator),
      );
      expect(tester.widget<LinearProgressIndicator>(line).value, 0.4);
      expect(
        tester.getTopLeft(line).dy,
        tester.getTopLeft(find.byType(PostImageArea)).dy,
      );
    });

    displayTest('an image that does not load says so and offers a retry', (
      tester,
    ) async {
      await start(tester);
      await show(tester, [
        imagePost(),
      ], images: const FailingImageCacheManager());

      expect(find.text('The image did not load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    displayTest('a blacklisted post names the entries that hide it', (
      tester,
    ) async {
      await start(tester, denylist: ['tag_2', 'tag_9']);
      final PostFilter filter = PostFilter(env.client);
      addTearDown(filter.dispose);
      await show(tester, [
        samplePost(
          file: 'http://example.invalid/1.jpg',
          tags: const {
            'general': ['tag_1', 'tag_2'],
          },
        ),
      ], filter: filter);

      expect(find.text('Hidden by your blacklist'), findsOneWidget);
      expect(
        tester
            .widgetList<PostBlacklistEntry>(find.byType(PostBlacklistEntry))
            .map((e) => e.entry),
        ['tag_2'],
      );
    });

    displayTest('a deleted post gives its reason and opens where it went', (
      tester,
    ) async {
      await start(tester);
      await show(tester, [
        samplePost(
          id: 3072,
          isDeleted: true,
          relationships: const Relationships(
            parentId: 1000,
            hasChildren: false,
            hasActiveChildren: null,
            children: [],
          ),
        ),
      ]);

      expect(find.text('This post was deleted'), findsOneWidget);
      expect(
        find.textContaining('Recorded text with', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Open #1000'), findsOneWidget);
    });

    displayTest('a file withheld from guests asks them to sign in', (
      tester,
    ) async {
      await start(tester, signedIn: false);
      await show(tester, [samplePost()]);

      expect(find.text('Sign in to see this post'), findsOneWidget);

      await tester.runAsync(() => env.signIn(credentials: true));
      await show(tester, [samplePost()]);

      expect(find.text('Sign in to see this post'), findsNothing);
      expect(find.text('This file is not available'), findsOneWidget);
    });

    displayTest('a file the app cannot show names its kind and opens outside', (
      tester,
    ) async {
      await start(tester);
      await show(tester, [
        samplePost(
          ext: 'swf',
          size: 2516582,
          file: 'http://example.invalid/1.swf',
        ),
      ]);

      expect(find.text('SWF files do not play here'), findsOneWidget);
      expect(find.text('Flash, 2.4 MB'), findsOneWidget);
      expect(find.text('Open in browser'), findsOneWidget);
    });
  });
}
