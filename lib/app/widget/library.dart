import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/traits/traits.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:relative_time/relative_time.dart';

String savedSearchNamesWords(Iterable<Follow> follows) {
  final List<String> names = [
    if (follows.any((e) => e.isSubscription)) 'Timeline',
    for (final Follow follow in savedSearchesOf(follows))
      follow.title ?? 'Unnamed',
  ];
  if (names.isEmpty) return 'Nothing saved yet';
  return [
    names.take(2).join(', '),
    if (names.length > 2) '+${names.length - 2}',
  ].join(' ');
}

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    void open(WidgetBuilder builder) =>
        Navigator.of(context).push(MaterialPageRoute(builder: builder));
    return Scaffold(
      body: QueryBuilder(
        query: client.follows.useAll(),
        builder: (context, follows) {
          final List<Follow> all = follows.data ?? const [];
          final int subscriptions = all.where((e) => e.isSubscription).length;
          return LargeTitleScrollView(
            title: 'Library',
            subtitle: LibrarySummary(follows: all),
            slivers: [
              SliverBottomInsetPadding(
                sliver: SliverList.list(
                  children: [
                    const LibraryFavorites(),
                    LinkRow(
                      icon: Icons.bookmark,
                      title: const Text('Saved searches'),
                      loading: follows.isPending,
                      subtitle: follows.data != null
                          ? savedSearchNamesWords(all)
                          : null,
                      badge: unseenWords(all),
                      chevron: true,
                      onTap: () => open(
                        (context) => SavedSearchesPage(
                          onTimeline: () => openTimeline(context),
                        ),
                      ),
                    ),
                    LinkRow(
                      icon: Icons.person_add,
                      title: const Text('Subscriptions'),
                      loading: follows.isPending,
                      subtitle: follows.data == null
                          ? null
                          : subscriptions == 0
                          ? 'None yet'
                          : countWords(subscriptions, 'tag'),
                      chevron: true,
                      onTap: () =>
                          open((context) => const FollowsSubscriptionsPage()),
                    ),
                    QueryBuilder(
                      query: client.histories.useLatest(),
                      builder: (context, latest) => LinkRow(
                        icon: Icons.history,
                        title: const Text('History'),
                        loading: latest.isPending,
                        subtitle: switch (latest.data) {
                          final History entry =>
                            '${entry.title ?? entry.link}, '
                                '${entry.visitedAt.relativeTime(context)}',
                          null => 'Nothing visited yet',
                        },
                        chevron: true,
                        onTap: () => open((context) => const HistoriesPage()),
                      ),
                    ),
                    ValueListenableBuilder(
                      valueListenable: client.traits,
                      builder: (context, traits, child) => LinkRow(
                        icon: Icons.block,
                        title: const Text('Blacklist'),
                        subtitle: countWords(traits.denylist.length, 'line'),
                        chevron: true,
                        onTap: () => open((context) => const DenyListPage()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class LibrarySummary extends StatelessWidget {
  const LibrarySummary({super.key, required this.follows});

  final List<Follow> follows;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String? username = client.identity.username;
    final String? news = unseenWords(follows);
    Widget lines(String? favorites) => Text(
      [?favorites, if (news != null) '$news in your saved searches'].join('\n'),
    );
    if (username == null) return lines(null);
    return QueryBuilder(
      query: client.users.useGetByName(name: username),
      builder: (context, user) =>
          lines(switch (user.data?.stats?.favoriteCount) {
            final int count => countWords(count, 'favorite'),
            null when user.data == null && !user.isError => '… favorites',
            null => null,
          }),
    );
  }
}

void openTimeline(BuildContext context) {
  context.read<Settings>().browseFeed.value = BrowseFeed.timeline;
  context.read<ShellController>().select(ShellTab.browse);
}

class LibraryFavorites extends StatelessWidget {
  const LibraryFavorites({super.key});

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String? username = client.identity.username;
    Widget row({String? subtitle, bool loading = false, Widget? below}) =>
        LinkRow(
          icon: Icons.favorite,
          iconColor: Theme.of(context).colorScheme.primary,
          title: const Text('Favorites'),
          subtitle: subtitle,
          loading: loading,
          chevron: true,
          below: below,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const FavoritesPage()),
          ),
        );
    if (username == null) return row();
    return QueryBuilder(
      query: client.users.useGetByName(name: username),
      builder: (context, user) => QueryBuilder(
        query: client.posts.useFavorites(),
        builder: (context, favorites) {
          final List<int> covers =
              (favorites.data?.pages.firstOrNull ?? const <int>[])
                  .take(4)
                  .toList();
          return row(
            loading: user.isPending,
            subtitle: switch (user.data?.stats?.favoriteCount) {
              final int count =>
                '${NumberFormat.decimalPattern('en').format(count)} posts',
              null => null,
            },
            below: Padding(
              padding: const EdgeInsets.fromLTRB(56, 0, 16, 14),
              child: Row(
                spacing: 4,
                children: [
                  for (int i = 0; i < 4; i++)
                    Expanded(
                      child: SizedBox(
                        height: 96,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppStyle.of(context).smallRadius,
                          ),
                          child: PostCover(
                            id: i < covers.length ? covers[i] : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
