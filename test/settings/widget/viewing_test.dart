import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notified_preferences/notified_preferences.dart';

void main() {
  late Settings settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = await Settings.getInstance();
  });

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: ViewingSettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the title line says how videos start', (tester) async {
    settings.muteVideos.value = true;
    settings.videoResolution.value = VideoResolution.high;
    await show(tester);

    expect(find.text('Videos start muted, at 720p'), findsOneWidget);

    settings.muteVideos.value = false;
    settings.videoResolution.value = VideoResolution.source;
    await tester.pump();

    expect(
      find.text('Videos start with sound, in their original quality'),
      findsOneWidget,
    );
  });

  testWidgets('tapping a switch row flips its setting', (tester) async {
    settings.muteVideos.value = false;
    await show(tester);

    await tester.tap(find.text('Start muted'));
    await tester.pump();

    expect(settings.muteVideos.value, isTrue);
  });

  testWidgets('quality offers lower, 720p and original', (tester) async {
    settings.videoResolution.value = VideoResolution.standard;
    await show(tester);

    await tester.tap(find.text('Original'));
    await tester.pump();

    expect(settings.videoResolution.value, VideoResolution.source);
    expect(
      tester
          .widget<Segments<VideoResolution>>(
            find.byType(Segments<VideoResolution>),
          )
          .values
          .map(videoQualityLabel),
      ['Lower', '720p', 'Original'],
    );
  });
}
