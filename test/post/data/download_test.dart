import 'package:e1547/post/post.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/posts.dart';

void main() {
  test('names a download after its artists and id', () {
    expect(
      samplePost(
        id: 7,
        tags: {
          'artist': ['tester', 'conditional_dnp', 'helper'],
        },
      ).downloadFileName,
      'tester, helper - 7.${samplePost().ext}',
    );
    expect(samplePost(id: 7).downloadFileName, '7.${samplePost().ext}');
  });

  test('leaves out artists who do not fit a file name', () {
    expect(
      samplePost(
        id: 7,
        tags: {
          'artist': [
            for (int i = 0; i < 20; i++) 'tester_$i'.padRight(12, 'x'),
          ],
        },
      ).downloadFileName,
      '7.${samplePost().ext}',
    );
  });

  test('downloads the mp4 variant on iOS and the original elsewhere', () {
    final Post video = samplePost(file: 'original.webm', mp4: 'variant.mp4');
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(video.downloadUrl, 'variant.mp4');
    expect(samplePost(file: 'original.webm').downloadUrl, 'original.webm');

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(video.downloadUrl, 'original.webm');
  });
}
