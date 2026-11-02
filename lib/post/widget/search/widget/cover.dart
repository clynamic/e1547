import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PostCover extends StatelessWidget {
  const PostCover({
    super.key,
    required this.id,
    this.size = PostImageSize.preview,
    this.adaptive = false,
  });

  final int? id;
  final PostImageSize size;
  final bool adaptive;

  static const double emptyRatio = 0.8;

  @override
  Widget build(BuildContext context) {
    final Widget empty = ColoredBox(
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
    );
    Widget shape(Widget child, double ratio) => adaptive
        ? AspectRatio(aspectRatio: ratio, child: child)
        : SizedBox.expand(child: child);
    Widget marked(IconData icon) => shape(
      Stack(
        fit: StackFit.expand,
        children: [
          empty,
          Center(child: Icon(icon, color: dimTextColor(context))),
        ],
      ),
      emptyRatio,
    );
    if (isSkeleton(context)) {
      return shape(
        const Bone(width: double.infinity, height: double.infinity),
        emptyRatio,
      );
    }
    final int? id = this.id;
    if (id == null) return shape(empty, emptyRatio);
    return QueryBuilder(
      query: context.watch<Client>().posts.useGet(id: id),
      builder: (context, state) {
        if (state.error is QueryMissingException) {
          return marked(postUnavailableIcon(context));
        }
        final Post? post = state.data;
        final FilterController<Post>? filter = context
            .watch<FilterController<Post>?>();
        if (post == null) return shape(empty, emptyRatio);
        if (filter != null && !filter.filter(post)) {
          return marked(Icons.block);
        }
        return shape(
          Stack(
            fit: StackFit.expand,
            children: [
              empty,
              PostTileOverlay(
                post: post,
                child: PostImageWidget(
                  post: post,
                  size: size,
                  fit: BoxFit.cover,
                  showProgress: false,
                  withLowRes: false,
                ),
              ),
            ],
          ),
          post.file == null ? emptyRatio : post.aspectRatio.clamp(0.6, 1.4),
        );
      },
    );
  }
}

class CoverRow extends StatelessWidget {
  const CoverRow({
    super.key,
    required this.cover,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final int? cover;
  final String title;
  final Widget subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppStyle.of(context).line)),
        ),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(
              width: 36,
              height: 44,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                child: PostCover(id: cover),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                  DefaultTextStyle.merge(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: dimTextColor(context),
                    ),
                    child: subtitle,
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

int coverCardColumns(BuildContext context) =>
    (TileLayout.of(context).crossAxisCount * 0.5).round().clamp(2, 8);

class CoverCard extends StatelessWidget {
  const CoverCard({
    super.key,
    required this.cover,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.onLongPress,
  });

  final Widget cover;
  final String title;
  final Widget subtitle;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(
              AppStyle.of(context).smallRadius,
            ),
            child: cover,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              ),
              DefaultTextStyle.merge(
                style: TextStyle(fontSize: 12, color: dimTextColor(context)),
                child: subtitle,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class SliverCoverCardGrid<T extends Object> extends StatelessWidget {
  const SliverCoverCardGrid({
    super.key,
    required this.state,
    required this.query,
    required this.itemBuilder,
    required this.ghost,
    required this.empty,
    required this.error,
  });

  final InfiniteQueryStatus<List<T>, int> state;
  final InfiniteQuery<List<int>, int> query;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final T Function(int index) ghost;
  final String empty;
  final String error;

  @override
  Widget build(BuildContext context) => SliverSkeletonPaging<T>(
    state: state.paging,
    fetchNextPage: query.getNextPage,
    ghost: ghost,
    builder: (context, paging, fetchNextPage) =>
        PagedSliverMasonryGrid<int, T>.count(
          showNewPageProgressIndicatorAsGridChild: false,
          showNewPageErrorIndicatorAsGridChild: false,
          showNoMoreItemsIndicatorAsGridChild: false,
          state: paging,
          fetchNextPage: fetchNextPage,
          crossAxisCount: coverCardColumns(context),
          crossAxisSpacing: 8,
          builderDelegate: defaultPagedChildBuilderDelegate<T>(
            onRetry: query.getNextPage,
            itemBuilder: (context, item, index) => ImageCacheSizeProvider(
              size: TileLayout.of(context).tileSize * 2,
              child: itemBuilder(context, item),
            ),
            onEmpty: Text(empty),
            onError: Text(error),
          ),
        ),
  );
}

class CardCover extends StatelessWidget {
  const CardCover({super.key, required this.id});

  final int? id;

  @override
  Widget build(BuildContext context) {
    final TileLayoutData layout = TileLayout.of(context);
    if (layout.stagger == GridQuilt.vertical) {
      return PostCover(id: id, size: PostImageSize.sample, adaptive: true);
    }
    return AspectRatio(
      aspectRatio: 1 / layout.tileHeightFactor,
      child: PostCover(id: id, size: PostImageSize.sample),
    );
  }
}
