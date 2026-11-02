import 'package:e1547/set/set.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each set order asks e621 for the sort it names', () {
    expect(
      {
        for (final PostSetOrder order in PostSetOrder.values)
          order: PostSetParams(order: order).toQuery()['search[order]'],
      },
      {
        PostSetOrder.updatedAt: 'updated_at',
        PostSetOrder.name: 'name',
        PostSetOrder.shortname: 'shortname',
        PostSetOrder.postCount: 'post_count',
        PostSetOrder.oldest: 'created_at',
      },
    );
  });

  test('a short name is searched as given', () {
    expect(
      const PostSetParams(
        shortname: 'riolu_faves',
      ).toQuery()['search[shortname]'],
      'riolu_faves',
    );
  });
}
