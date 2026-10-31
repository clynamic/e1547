import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/posts.dart';

void main() {
  setUpAll(initializeTestApp);

  late TestEnvironment env;

  setUp(() async => env = await TestEnvironment.start());

  tearDown(() => env.dispose());

  Future<void> show(WidgetTester tester, List<Post> posts) async {
    await tester.pumpWidget(
      env.app(
        Scaffold(
          body: Row(
            children: [
              for (final Post post in posts)
                SizedBox(width: 150, height: 200, child: PostTile(post: post)),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('favorites on tiles marks only the favorited posts', (
    tester,
  ) async {
    env.settings.tileInfo.value = TileInfo.favorites;
    await show(tester, [samplePost(isFavorited: true), samplePost(id: 2)]);

    expect(find.byType(FavoritePlate), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PostTile).first,
        matching: find.byType(FavoritePlate),
      ),
      findsOneWidget,
    );
    expect(find.byType(PostInfoBar), findsNothing);
  });

  testWidgets('all post info shows the info bar and no plate', (tester) async {
    env.settings.tileInfo.value = TileInfo.all;
    await show(tester, [samplePost(isFavorited: true)]);

    expect(find.byType(PostInfoBar), findsOneWidget);
    expect(find.byType(FavoritePlate), findsNothing);
  });
}
