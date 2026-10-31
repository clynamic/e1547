import 'package:dio/dio.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notified_preferences/notified_preferences.dart';
import 'package:pub_semver/pub_semver.dart';

import '../../_support/harness.dart';

Future<void> mockInfo({Source source = Source.UNKNOWN, String? email}) =>
    AppInfo.initializeMock(
      developer: 'test',
      github: 'example/app',
      discord: 'invite',
      website: 'example.invalid',
      kofi: 'tester',
      email: email,
      forumTopicId: null,
      appName: 'e1547',
      packageName: 'net.e1547',
      version: '21.0.0',
      buildNumber: '1',
      source: source,
    );

Donor donor(String name, double amount, {String? handle}) => Donor(
  name: name,
  handles: {'e621': ?handle},
  donations: [
    Donation(
      amount: amount,
      currency: 'USD',
      date: DateTime(2026),
      platform: 'kofi',
    ),
  ],
);

class FakeAppInfoClient extends AppInfoClient {
  FakeAppInfoClient({required super.queryCache});

  List<AppVersion> versions = [];

  @override
  Future<List<AppVersion>> getNewVersions({bool beta = false}) async =>
      versions;

  @override
  Future<List<Donor>> getBundledDonors() async => [];

  @override
  Future<List<Donor>> getDonors() async => [];
}

void main() {
  setUpAll(initializeTestApp);

  tearDown(initializeTestApp);

  Future<void> show(WidgetTester tester, Widget child) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  test('an update shows once versions came back, a failure only on error', () {
    final DateTime now = DateTime(2026);
    expect(
      versionStateOf(QuerySuccess(timeCreated: now, data: const [])),
      VersionState.newest,
    );
    expect(
      versionStateOf(
        QuerySuccess(
          timeCreated: now,
          data: [AppVersion(version: Version(21, 1, 0))],
        ),
      ),
      VersionState.update,
    );
    expect(
      versionStateOf(QueryInitial<List<AppVersion>>(timeCreated: now)),
      VersionState.looking,
    );
    expect(
      versionStateOf(
        QueryError<List<AppVersion>>(
          timeCreated: now,
          stackTrace: StackTrace.empty,
          error: 'offline',
        ),
      ),
      VersionState.failed,
    );
  });

  testWidgets('an update names the new version and the one you have', (
    tester,
  ) async {
    int updates = 0;
    await show(
      tester,
      AboutUpdateCard(
        current: '21.0.0',
        versions: [AppVersion(version: Version(21, 1, 0))],
        onUpdate: () => updates++,
      ),
    );

    expect(find.text('21.1.0 is out'), findsOneWidget);
    expect(find.text('You have 21.0.0'), findsOneWidget);

    await tester.tap(find.text('Update'));

    expect(updates, 1);
  });

  testWidgets('links show the ones the app has, Ko-fi only off the store', (
    tester,
  ) async {
    await mockInfo(email: 'mail@example.invalid');
    await show(tester, const AboutLinks());

    expect(
      [
        'Source code',
        'Chat with us',
        'Website',
        'Support the app',
        'Write to us',
        'Rate it',
      ].every((title) => find.text(title).evaluate().isNotEmpty),
      isTrue,
    );
    expect(find.text('Forum thread'), findsNothing);

    await mockInfo(source: Source.IS_INSTALLED_FROM_PLAY_STORE);
    await show(tester, const AboutLinks(key: ValueKey('store')));

    expect(find.text('Support the app'), findsNothing);
    expect(find.text('Write to us'), findsNothing);
    expect(find.text('Rate it'), findsOneWidget);
  });

  testWidgets('donors read largest first, with a way to write in', (
    tester,
  ) async {
    await mockInfo(email: 'mail@example.invalid');
    await show(
      tester,
      AboutDonorsCard(donors: [donor('small', 3), donor('large', 12)]),
    );

    expect(
      tester.getTopLeft(find.text('large')).dy,
      lessThan(tester.getTopLeft(find.text('small')).dy),
    );
    expect(find.text(r'$12.00'), findsOneWidget);
    expect(find.text('Not on the list? Write to us'), findsOneWidget);
  });

  testWidgets('without donors there is no donors card', (tester) async {
    final DateTime now = DateTime(2026);
    await show(
      tester,
      donorsSection(
        QuerySuccess(timeCreated: now, data: const []),
        QuerySuccess(timeCreated: now, data: const []),
      ),
    );
    expect(find.text('Donors'), findsNothing);

    await show(
      tester,
      donorsSection(
        QuerySuccess(timeCreated: now, data: const []),
        QuerySuccess(timeCreated: now, data: [donor('large', 12)]),
      ),
    );
    expect(find.text('Donors'), findsOneWidget);
  });

  testWidgets('seven taps on the mark turn on developer mode', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(
          home: Scaffold(body: SizedBox(height: 340, child: AboutBanner())),
        ),
      ),
    );

    for (int i = 0; i < 6; i++) {
      await tester.tap(find.byType(AppIcon));
    }
    expect(settings.showDev.value, isFalse);

    await tester.tap(find.byType(AppIcon));
    await tester.pump();

    expect(settings.showDev.value, isTrue);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a release under the banner settles open or into the bar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: AboutPage()),
      ),
    );
    await tester.pump();
    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    const double range = aboutHeaderHeight - largeTitleBarHeight;

    Future<void> release(double distance) async {
      final TestGesture finger = await tester.startGesture(
        tester.getCenter(find.text('Rate it')),
      );
      for (int i = 0; i < 6; i++) {
        await finger.moveBy(Offset(0, -distance / 6));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 100));
      await finger.up();
      for (int i = 0; i < 19; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await release(range * 0.3);
    expect(position.pixels, closeTo(0, 1));

    await release(range * 0.7);
    expect(position.pixels, closeTo(range, 1));
  });

  testWidgets('scrolled, the bar names the page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: AboutPage()),
      ),
    );
    await tester.pump();
    double title() => tester
        .widget<Opacity>(
          find.ancestor(
            of: find.text('About e1547'),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;
    expect(title(), 0);

    await tester.drag(find.text('Rate it'), const Offset(0, -400));
    await tester.pump();

    expect(title(), 1);
  });

  testWidgets('pulling down shows the hexagon below the honeycomb', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: AboutPage()),
      ),
    );
    await tester.pump();

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('Rate it')),
    );
    await gesture.moveBy(const Offset(0, 60));
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();

    expect(find.byType(HexagonalLoadingIndicator), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(HexagonalLoadingIndicator)).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AboutBanner)).dy),
    );
    await gesture.up();
    await tester.pumpAndSettle();
  });

  group('after a refresh', () {
    final DateTime then = DateTime.now().subtract(const Duration(minutes: 5));
    final DateTime now = DateTime.now();
    QueryState<List<AppVersion>> versions(String version) => QuerySuccess(
      timeCreated: now,
      data: [AppVersion(version: Version.parse(version))],
    );

    Future<void> showNote(WidgetTester tester, RefreshNoteBuilder note) =>
        tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: testLocalizations,
            home: Scaffold(body: Builder(builder: (c) => note(c, () {}))),
          ),
        );

    testWidgets('a failed refresh says GitHub did not answer, with Retry', (
      tester,
    ) async {
      final RefreshNoteBuilder? note = aboutRefreshNote(
        before: aboutSnapshot(versions('21.1.0'), null),
        since: then,
        versions: QueryError(
          timeCreated: now,
          stackTrace: StackTrace.empty,
          error: DioException(requestOptions: RequestOptions()),
        ),
        donors: null,
      );
      await showNote(tester, note!);

      expect(find.text('GitHub did not answer.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('a refresh that brought nothing new says so', (tester) async {
      final RefreshNoteBuilder? note = aboutRefreshNote(
        before: aboutSnapshot(versions('21.1.0'), null),
        since: then,
        versions: versions('21.1.0'),
        donors: null,
      );
      await showNote(tester, note!);

      expect(find.text('Up to date'), findsOneWidget);
    });

    test('a refresh that brought something new leaves no note', () {
      expect(
        aboutRefreshNote(
          before: aboutSnapshot(versions('21.1.0'), null),
          since: then,
          versions: versions('21.2.0'),
          donors: null,
        ),
        isNull,
      );
    });
  });

  displayTest('pulling to refresh leaves a note on the page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    final FakeAppInfoClient client = FakeAppInfoClient(
      queryCache: CachedQuery.asNewInstance()
        ..config(
          config: const GlobalQueryConfig(
            cacheDuration: Duration(milliseconds: 1),
          ),
        ),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<Settings>.value(value: settings),
          Provider<AppInfoClient>.value(value: client),
        ],
        child: const MaterialApp(
          localizationsDelegates: testLocalizations,
          home: AboutPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Rate it'), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(find.text('Up to date'), findsOneWidget);
  });

  testWidgets('the banner scrolls at half the speed of the page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: const MaterialApp(home: AboutPage()),
      ),
    );
    await tester.pump();
    final double resting = tester.getTopLeft(find.byType(AboutBanner)).dy;
    final double row = tester.getTopLeft(find.text('Rate it')).dy;

    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(100);
    await tester.pump();

    expect(tester.getTopLeft(find.text('Rate it')).dy, row - 100);
    expect(tester.getTopLeft(find.byType(AboutBanner)).dy, resting - 50);
  });

  testWidgets('Back sits at the foot of the banner and stops in the bar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final Settings settings = await Settings.getInstance();
    final GlobalKey<NavigatorState> navigator = GlobalKey();
    await tester.pumpWidget(
      Provider<Settings>.value(
        value: settings,
        child: MaterialApp(navigatorKey: navigator, home: const SizedBox()),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (context) => const AboutPage()),
    );
    await tester.pumpAndSettle();
    final ScrollPosition position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    double back() => tester.getTopLeft(find.byType(BackButton)).dy;

    expect(back(), aboutHeaderHeight - largeTitleFootHeight);

    final TestGesture pull = await tester.startGesture(
      tester.getCenter(find.text('Rate it')),
    );
    await pull.moveBy(const Offset(0, 60));
    await pull.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(position.pixels, lessThan(0));
    expect(back(), aboutHeaderHeight - largeTitleFootHeight);
    await pull.moveBy(const Offset(0, -120));
    await pull.up();
    await tester.pumpAndSettle();

    position.jumpTo(100);
    await tester.pump();

    expect(back(), aboutHeaderHeight - largeTitleFootHeight - 100);

    position.jumpTo(600);
    await tester.pump();

    expect(back(), (largeTitleBarHeight - largeTitleFootHeight) / 2);
  });
}
