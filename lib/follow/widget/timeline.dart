import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class BrowseTimeline extends StatelessWidget {
  const BrowseTimeline({super.key, required this.top, required this.dimmed});

  final SliverTop top;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return FilterControllerProvider(
      create: (_) => PostFilter(client),
      keys: (_) => [client],
      child: QueryBuilder(
        query: client.follows.useTimelineTags(),
        builder: (context, state) {
          final Map<FollowType, List<String>>? tags = state.data;
          if (tags == null) {
            return CustomScrollView(
              slivers: [
                ...top(null),
                PostTimelineSliver(
                  state: PagingState<int, Post>(isLoading: true),
                  fetchNextPage: () {},
                ),
              ],
            );
          }
          final List<String> followed = [
            ...tags[FollowType.update] ?? const <String>[],
            ...tags[FollowType.notify] ?? const <String>[],
          ];
          if (followed.isEmpty) {
            return CustomScrollView(
              slivers: [
                ...top(null),
                SliverDim(
                  dimmed: dimmed,
                  sliver: const SliverFillRemaining(
                    hasScrollBody: false,
                    child: TimelineEmpty(),
                  ),
                ),
              ],
            );
          }
          return ChangeNotifierProvider(
            create: (_) => PostDisplayController(PostDisplayType.timeline),
            child: PostResults(
              query: client.posts.useByTags(tags: followed),
              top: top,
              dimmed: dimmed,
            ),
          );
        },
      ),
    );
  }
}

class TimelineEmpty extends StatelessWidget {
  const TimelineEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            'No subscriptions',
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
          ),
          Text(
            'The Timeline shows new posts from the tags you subscribe to: '
            'artists, characters, anything you search for.',
            style: TextStyle(color: dimTextColor(context), height: 1.4),
          ),
          Material(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(
              AppStyle.of(context).largeRadius,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).largeRadius,
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const FollowsSubscriptionsPage(),
                ),
              ),
              child: SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Add tags',
                          style: TextStyle(
                            fontSize: 15,
                            color: dimTextColor(context, lowTextOpacity),
                          ),
                        ),
                      ),
                      SizedBox.square(
                        dimension: 40,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(
                              AppStyle.of(context).smallRadius,
                            ),
                          ),
                          child: Icon(
                            Icons.add,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
