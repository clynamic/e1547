import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

PagedChildBuilderDelegate<Post> postPagedChildBuilderDelegate({
  required ItemWidgetBuilder<Post> itemBuilder,
  required PagingState<int, Post> state,
  required VoidCallback fetchNextPage,
}) {
  return PagedChildBuilderDelegate<Post>(
    itemBuilder: itemBuilder,
    firstPageErrorIndicatorBuilder: (context) =>
        LoadFailure(error: state.error, onRetry: fetchNextPage),
    noItemsFoundIndicatorBuilder: (context) => const PostResultsEmpty(),
    newPageProgressIndicatorBuilder: (context) =>
        const LoadMoreFooter(state: HexagonState.loading),
    newPageErrorIndicatorBuilder: (context) => LoadMoreFooter(
      state: HexagonState.failed,
      label: Text('Page ${(state.keys?.lastOrNull ?? 0) + 1} did not load'),
      onRetry: fetchNextPage,
    ),
    noMoreItemsIndicatorBuilder: (context) => const LoadMoreFooter(
      state: HexagonState.end,
      label: Text('No more posts'),
    ),
  );
}

class PostResultsEmpty extends StatelessWidget {
  const PostResultsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final PostFilter? filter = context.watch<PostFilter?>();
    if (filter != null &&
        filter.denying &&
        filter.tracked.isNotEmpty &&
        filter.tracked.every((post) => !filter.filter(post))) {
      return PostResultsHidden(filter: filter);
    }
    final PostParamsController? params = context.watch<PostParamsController?>();
    final List<String> terms = TagMap(params?.value.tags).tags;
    return ResultsMessage(
      title: 'No posts',
      action: params == null || !params.canSearch || terms.isEmpty
          ? null
          : ResultsButton(
              label: 'Remove ${terms.last}',
              icon: Icons.close,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => PostsPage(
                    params: PostParams(
                      tags: terms.sublist(0, terms.length - 1).join(' '),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class PostResultsHidden extends StatelessWidget {
  const PostResultsHidden({super.key, required this.filter});

  final PostFilter filter;

  @override
  Widget build(BuildContext context) {
    final List<MapEntry<String, int>> lines =
        filter.matchCountsByEntry.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final int hidden = filter.blockedCount;
    final BorderSide line = BorderSide(color: AppStyle.of(context).line);
    return ResultsMessage(
      icon: Icon(Icons.block, size: 28, color: Colors.red.shade300),
      title: '${countWords(hidden, 'post')} hidden',
      body: 'Your blacklist hides the posts on this page.',
      details: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppStyle.of(context).line)),
          ),
          child: Column(
            children: [
              for (final MapEntry(key: entry, value: count) in lines)
                Container(
                  height: 48,
                  decoration: BoxDecoration(border: Border(bottom: line)),
                  child: Row(
                    spacing: 10,
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 13,
                            color: dimTextColor(context),
                          ),
                        ),
                      ),
                      Expanded(child: QueryChipRow(query: entry)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      action: ResultsButton(
        label: 'Show ${countWords(hidden, 'post')}',
        onPressed: () => filter.denying = false,
      ),
    );
  }
}

class RefreshFailedNote extends StatelessWidget {
  const RefreshFailedNote({
    super.key,
    required this.error,
    this.onRetry,
    this.host,
  });

  final Object? error;
  final VoidCallback? onRetry;
  final String? host;

  @override
  Widget build(BuildContext context) {
    final String host = this.host ?? hostWords(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Flexible(
          child: RefreshNote(
            isConnectionError(error)
                ? '$host did not answer.'
                : '$host answered with an error.',
          ),
        ),
        if (onRetry case final onRetry?) RetryButton(onPressed: onRetry),
      ],
    );
  }
}
