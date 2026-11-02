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

class CoverRowSkeleton extends StatelessWidget {
  const CoverRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppStyle.of(context).line)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 36,
            height: 44,
            decoration: BoxDecoration(
              color: AppStyle.of(context).skeleton,
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).smallRadius,
              ),
            ),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(fontSize: 14, widthFactor: 0.6),
                SkeletonLine(fontSize: 12, widthFactor: 0.4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CoverCardSkeleton extends StatelessWidget {
  const CoverCardSkeleton({super.key, this.coverRatio});

  final double? coverRatio;

  @override
  Widget build(BuildContext context) {
    final Color color = AppStyle.of(context).skeleton;
    final int columns = coverCardColumns(context);
    final double screen = MediaQuery.sizeOf(context).height;
    Widget card(double cover) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Container(
            height: cover,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).smallRadius,
              ),
            ),
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(fontSize: 14, widthFactor: 0.8),
              SkeletonLine(fontSize: 12, widthFactor: 0.5),
            ],
          ),
        ],
      ),
    );
    return SizedBox(
      height: screen,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double width =
              (constraints.maxWidth - 8 * (columns - 1)) / columns;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  for (int column = 0; column < columns; column++)
                    Expanded(
                      child: Column(
                        children: [
                          for (final double cover
                              in coverRatio != null
                                  ? List.filled(
                                      (screen / (width * coverRatio!)).ceil(),
                                      width * coverRatio!,
                                    )
                                  : PostGridSkeleton.masonry(
                                      PostGridSkeleton.ratios[column %
                                          PostGridSkeleton.ratios.length],
                                      width,
                                      screen,
                                    ))
                            card(cover),
                        ],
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

class SliverCoverCardGrid<T> extends StatelessWidget {
  const SliverCoverCardGrid({
    super.key,
    required this.state,
    required this.query,
    required this.itemBuilder,
    required this.skeleton,
    required this.empty,
    required this.error,
  });

  final InfiniteQueryStatus<List<T>, int> state;
  final InfiniteQuery<List<int>, int> query;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget skeleton;
  final String empty;
  final String error;

  @override
  Widget build(BuildContext context) => PagedSliverMasonryGrid<int, T>.count(
    showNewPageProgressIndicatorAsGridChild: false,
    showNewPageErrorIndicatorAsGridChild: false,
    showNoMoreItemsIndicatorAsGridChild: false,
    state: state.paging,
    fetchNextPage: query.getNextPage,
    crossAxisCount: coverCardColumns(context),
    crossAxisSpacing: 8,
    builderDelegate: defaultPagedChildBuilderDelegate<T>(
      onRetry: query.getNextPage,
      itemBuilder: (context, item, index) => ImageCacheSizeProvider(
        size: TileLayout.of(context).tileSize * 2,
        child: itemBuilder(context, item),
      ),
      onLoading: skeleton,
      onEmpty: Text(empty),
      onError: Text(error),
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

double? cardCoverRatio(BuildContext context) {
  final TileLayoutData layout = TileLayout.of(context);
  return layout.stagger == GridQuilt.vertical ? null : layout.tileHeightFactor;
}
