import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PostList extends StatelessWidget {
  const PostList({super.key, this.displayType});

  final PostDisplayType? displayType;

  @override
  Widget build(BuildContext context) => PostPageQueryBuilder(
    builder: (context, state, query) => RefreshShortcuts(
      onRefresh: query.invalidate,
      child: CustomScrollView(
        primary: true,
        physics: refreshPhysics,
        slivers: [
          SliverHexagonRefresh(onRefresh: query.invalidate),
          SliverBottomInsetPadding(
            padding: defaultListPadding.copyWith(
              bottom:
                  (Scaffold.maybeOf(context)?.hasFloatingActionButton ?? false)
                  ? defaultActionListBottomHeight
                  : defaultListPadding.bottom,
            ),
            sliver: SliverPostList(displayType: displayType),
          ),
        ],
      ),
    ),
  );
}

class SliverPostList extends StatelessWidget {
  const SliverPostList({super.key, this.displayType});

  final PostDisplayType? displayType;

  @override
  Widget build(BuildContext context) => PostPageQueryBuilder(
    builder: (context, state, query) => PostDisplaySliver(
      state: state.paging,
      fetchNextPage: query.getNextPage,
      displayType: displayType,
    ),
  );
}

class PostDisplaySliver extends StatelessWidget {
  const PostDisplaySliver({
    super.key,
    required this.state,
    required this.fetchNextPage,
    this.displayType,
  });

  final PagingState<int, Post> state;
  final VoidCallback fetchNextPage;
  final PostDisplayType? displayType;

  @override
  Widget build(BuildContext context) => switch (displayType ??
      context.watch<PostDisplayController?>()?.value ??
      PostDisplayType.grid) {
    PostDisplayType.grid => PostGridSliver(
      state: state,
      fetchNextPage: fetchNextPage,
    ),
    PostDisplayType.comic => PostComicSliver(
      state: state,
      fetchNextPage: fetchNextPage,
    ),
    PostDisplayType.timeline => PostTimelineSliver(
      state: state,
      fetchNextPage: fetchNextPage,
    ),
  };
}

class PostGridSliver extends StatelessWidget {
  const PostGridSliver({
    super.key,
    required this.state,
    required this.fetchNextPage,
  });

  final PagingState<int, Post> state;
  final VoidCallback fetchNextPage;

  @override
  Widget build(BuildContext context) {
    PagedChildBuilderDelegate<Post> buildBuilderDelegate(
      ItemWidgetBuilder<Post> itemBuilder,
    ) => postPagedChildBuilderDelegate(
      state: state,
      fetchNextPage: fetchNextPage,
      itemBuilder: itemBuilder,
    );

    Widget itemBuilder(context, item, index) => ImageCacheSizeProvider(
      size: TileLayout.of(context).tileSize * 2,
      child: PostTile(post: item),
    );

    return SliverSkeletonPaging<Post>(
      state: state,
      fetchNextPage: fetchNextPage,
      ghost: PostGhost.new,
      builder: (context, state, fetchNextPage) =>
          switch (TileLayout.of(context).stagger) {
            GridQuilt.square => PagedSliverGrid<int, Post>(
              showNewPageErrorIndicatorAsGridChild: false,
              showNewPageProgressIndicatorAsGridChild: false,
              showNoMoreItemsIndicatorAsGridChild: false,
              state: state,
              fetchNextPage: fetchNextPage,
              builderDelegate: buildBuilderDelegate(itemBuilder),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: TileLayout.of(context).crossAxisCount,
                childAspectRatio: 1 / TileLayout.of(context).tileHeightFactor,
              ),
            ),
            GridQuilt.vertical => PagedSliverMasonryGrid<int, Post>.count(
              showNewPageErrorIndicatorAsGridChild: false,
              showNewPageProgressIndicatorAsGridChild: false,
              showNoMoreItemsIndicatorAsGridChild: false,
              state: state,
              fetchNextPage: fetchNextPage,
              builderDelegate: buildBuilderDelegate(
                (context, item, index) => AspectRatio(
                  aspectRatio: item.aspectRatio.clamp(0.5, 2.0),
                  child: itemBuilder(context, item, index),
                ),
              ),
              crossAxisCount: TileLayout.of(context).crossAxisCount,
            ),
          },
    );
  }
}

class PostComicSliver extends StatelessWidget {
  const PostComicSliver({
    super.key,
    required this.state,
    required this.fetchNextPage,
  });

  final PagingState<int, Post> state;
  final VoidCallback fetchNextPage;

  @override
  Widget build(BuildContext context) {
    return SliverSkeletonPaging<Post>(
      state: state,
      fetchNextPage: fetchNextPage,
      ghost: PostGhost.new,
      builder: (context, state, fetchNextPage) => PagedSliverList(
        state: state,
        fetchNextPage: fetchNextPage,
        builderDelegate: postPagedChildBuilderDelegate(
          state: state,
          fetchNextPage: fetchNextPage,
          itemBuilder: (context, item, index) => Padding(
            padding:
                LimitedWidthLayout.maybeOf(context)?.padding ?? EdgeInsets.zero,
            child: ImageCacheSizeProvider(
              size: 800,
              child: PostComicTile(post: item),
            ),
          ),
        ),
      ),
    );
  }
}

class PostTimelineSliver extends StatelessWidget {
  const PostTimelineSliver({
    super.key,
    required this.state,
    required this.fetchNextPage,
  });

  final PagingState<int, Post> state;
  final VoidCallback fetchNextPage;

  @override
  Widget build(BuildContext context) {
    return SliverSkeletonPaging<Post>(
      state: state,
      fetchNextPage: fetchNextPage,
      ghost: PostGhost.new,
      builder: (context, state, fetchNextPage) => PagedSliverList(
        state: state,
        fetchNextPage: fetchNextPage,
        builderDelegate: postPagedChildBuilderDelegate(
          state: state,
          fetchNextPage: fetchNextPage,
          skeleton: const PostFeedSkeleton(),
          itemBuilder: (context, item, index) => Padding(
            padding:
                LimitedWidthLayout.maybeOf(context)?.padding ?? EdgeInsets.zero,
            child: ImageCacheSizeProvider(
              size: 800,
              child: PostFeedTile(post: item),
            ),
          ),
        ),
      ),
    );
  }
}
