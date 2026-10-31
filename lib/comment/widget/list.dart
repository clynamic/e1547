import 'package:e1547/comment/comment.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class SliverCommentList extends StatelessWidget {
  const SliverCommentList({super.key, this.artists = const [], this.media});

  final List<String> artists;
  final String? media;

  @override
  Widget build(BuildContext context) => CommentPageQueryBuilder(
    builder: (context, state, query) => SliverSkeletonPaging<Comment>(
      state: state.paging,
      fetchNextPage: query.getNextPage,
      ghost: CommentGhost.new,
      builder: (context, paging, fetchNextPage) =>
          PagedSliverList<int, Comment>(
            state: paging,
            fetchNextPage: fetchNextPage,
            builderDelegate: PagedChildBuilderDelegate<Comment>(
              itemBuilder: (context, item, index) =>
                  CommentTile(comment: item, artists: artists, media: media),
              firstPageErrorIndicatorBuilder: (context) => LoadMoreFooter(
                state: HexagonState.failed,
                label: const Text('The comments did not load'),
                onRetry: query.getNextPage,
              ),
              noItemsFoundIndicatorBuilder: (context) => const LoadMoreFooter(
                state: HexagonState.end,
                label: Text('No comments yet'),
              ),
              newPageProgressIndicatorBuilder: (context) =>
                  const LoadMoreFooter(state: HexagonState.loading),
              newPageErrorIndicatorBuilder: (context) => LoadMoreFooter(
                state: HexagonState.failed,
                label: const Text('More comments did not load'),
                onRetry: query.getNextPage,
              ),
              noMoreItemsIndicatorBuilder: (context) => const SizedBox.shrink(),
            ),
          ),
    ),
  );
}
