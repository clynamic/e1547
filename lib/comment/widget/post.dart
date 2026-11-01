import 'package:e1547/client/client.dart';
import 'package:e1547/comment/comment.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

String commentsWords(Post post, {CommentOrder order = CommentOrder.oldest}) {
  final List<String> artists = filterArtists(post.tags['artist'] ?? const []);
  return [
    '${post.commentCount}',
    if (order == CommentOrder.newest)
      'newest first'
    else if (artists.isNotEmpty)
      'on a post by ${artists.first}'
    else
      'on post #${post.id}',
  ].join(' · ');
}

Future<void> refreshComments(
  InfiniteQuery<List<int>, int> query,
  RefreshNoteController note,
) async {
  final List<int>? before = query.state.data?.pages.firstOrNull;
  await query.invalidate();
  final InfiniteQueryStatus<List<int>, int> after = query.state;
  if (after.isError) {
    final Object? error = after.error;
    note.value = (context, retry) =>
        RefreshFailedNote(error: error, onRetry: retry);
  } else if (before != null &&
      listEquals(before, after.data?.pages.firstOrNull)) {
    note.value = (context, retry) => const RefreshNote('Up to date');
  }
}

String commentOrderName(CommentOrder order) => switch (order) {
  CommentOrder.oldest => 'Oldest first',
  CommentOrder.newest => 'Newest first',
};

const double commentOrderExtent = 64;

class CommentOrderPicking extends ValueNotifier<bool> {
  CommentOrderPicking() : super(false);
}

class CommentOrderSegments extends StatelessWidget {
  const CommentOrderSegments({
    super.key,
    required this.order,
    required this.onPick,
  });

  final CommentOrder order;
  final ValueChanged<CommentOrder> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppStyle.of(context).well,
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            spacing: 4,
            children: [
              for (final CommentOrder value in const [
                CommentOrder.oldest,
                CommentOrder.newest,
              ])
                Expanded(
                  child: Material(
                    color: value == order
                        ? theme.colorScheme.primary.withValues(alpha: 0.16)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      AppStyle.of(context).smallRadius,
                    ),
                    child: InkWell(
                      onTap: () => onPick(value),
                      borderRadius: BorderRadius.circular(
                        AppStyle.of(context).smallRadius,
                      ),
                      child: SizedBox(
                        height: 40,
                        child: Center(
                          child: Text(
                            commentOrderName(value),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: value == order
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              color: value == order
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface.withValues(
                                      alpha: 0.7,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SliverCommentOrder extends StatefulWidget {
  const SliverCommentOrder({
    super.key,
    required this.open,
    required this.order,
    required this.onPick,
  });

  final bool open;
  final CommentOrder order;
  final ValueChanged<CommentOrder> onPick;

  @override
  State<SliverCommentOrder> createState() => _SliverCommentOrderState();
}

class _SliverCommentOrderState extends State<SliverCommentOrder>
    with SingleTickerProviderStateMixin {
  late final AnimationController unfold = AnimationController(
    vsync: this,
    duration: defaultAnimationDuration,
    value: widget.open ? 1 : 0,
  );

  @override
  void didUpdateWidget(covariant SliverCommentOrder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != oldWidget.open) {
      if (widget.open) {
        unfold.forward();
      } else {
        unfold.reverse();
      }
    }
  }

  @override
  void dispose() {
    unfold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: unfold,
    builder: (context, child) => SliverPersistentHeader(
      pinned: true,
      delegate: _CommentOrderDelegate(
        extent:
            Curves.easeOutCubic.transform(unfold.value) * commentOrderExtent,
        child: child!,
      ),
    ),
    child: CommentOrderSegments(order: widget.order, onPick: widget.onPick),
  );
}

class _CommentOrderDelegate extends SliverPersistentHeaderDelegate {
  _CommentOrderDelegate({required this.extent, required this.child});

  final double extent;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: ClipRect(
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minHeight: commentOrderExtent,
        maxHeight: commentOrderExtent,
        child: child,
      ),
    ),
  );

  @override
  bool shouldRebuild(covariant _CommentOrderDelegate oldDelegate) =>
      extent != oldDelegate.extent || child != oldDelegate.child;
}

class CommentTitleAction extends StatelessWidget {
  const CommentTitleAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailing,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: EdgeInsets.fromLTRB(12, 0, trailing == null ? 12 : 6, 0),
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [Text(label), ?trailing],
    ),
  );
}

class PostCommentsPage extends StatelessWidget {
  const PostCommentsPage({super.key, required this.postId});

  final int postId;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return NavBarCovered(
      child: FilterControllerProvider(
        create: (_) => CommentFilter(client),
        keys: (_) => [client],
        child: ChangeNotifierProvider(
          create: (_) => CommentParamsController(
            CommentParams(
              postId: postId,
              groupBy: CommentGroupBy.comment,
              order: CommentOrder.oldest,
            ),
          ),
          builder: (context, _) => MultiProvider(
            providers: [
              ChangeNotifierProvider<RefreshNoteController>(
                create: (_) => RefreshNoteController(),
              ),
              ChangeNotifierProvider<PostedComment>(
                create: (_) => PostedComment(),
              ),
              ChangeNotifierProvider<CommentOrderPicking>(
                create: (_) => CommentOrderPicking(),
              ),
            ],
            builder: (context, _) => QueryBuilder(
              query: client.posts.useGet(id: postId),
              builder: (context, state) {
                final Post? post = state.data;
                final List<String> artists = filterArtists(
                  post?.tags['artist'] ?? const [],
                );
                final CommentParamsController params = context
                    .watch<CommentParamsController>();
                final CommentOrder order = params.value.order;
                final CommentOrderPicking picking = context
                    .watch<CommentOrderPicking>();
                return Scaffold(
                  body: GestureDetector(
                    onTap: picking.value ? () => picking.value = false : null,
                    child: CommentPageQueryBuilder(
                      builder: (context, comments, query) =>
                          PostedCommentReveal(
                            comments: comments.data?.pages
                                .expand((e) => e)
                                .toList(),
                            child: LargeTitleScrollView(
                              onRefresh: () => refreshComments(
                                query,
                                context.read<RefreshNoteController>(),
                              ),
                              title: 'Comments',
                              subtitle: Text(
                                post == null
                                    ? loadingWords
                                    : commentsWords(post, order: order),
                              ),
                              actions: [
                                CommentTitleAction(
                                  label: commentOrderName(order),
                                  trailing: Icon(
                                    picking.value
                                        ? Icons.arrow_drop_up
                                        : Icons.arrow_drop_down,
                                    size: 20,
                                    color: picking.value
                                        ? Theme.of(context).colorScheme.primary
                                        : dimTextColor(context),
                                  ),
                                  onPressed: () =>
                                      picking.value = !picking.value,
                                ),
                                if (client.hasLogin)
                                  CommentTitleAction(
                                    label: 'Write',
                                    onPressed: () => writeComment(
                                      context: context,
                                      postId: postId,
                                    ),
                                  ),
                              ],
                              background: post == null
                                  ? null
                                  : ContentHero(
                                      tag: post.link,
                                      content: FittedContent(
                                        fit: BoxFit.cover,
                                        aspectRatio: post.aspectRatio,
                                      ),
                                      child: PostImageWidget(
                                        post: post,
                                        size: PostImageSize.sample,
                                        fit: BoxFit.cover,
                                        showProgress: false,
                                        withLowRes: false,
                                      ),
                                    ),
                              slivers: [
                                SliverCommentOrder(
                                  open: picking.value,
                                  order: order,
                                  onPick: (value) {
                                    picking.value = false;
                                    params.update(
                                      (p) => p.copyWith(order: value),
                                    );
                                  },
                                ),
                                SliverDim(
                                  dimmed: picking.value,
                                  sliver: SliverPadding(
                                    padding: EdgeInsets.only(
                                      bottom: MediaQuery.paddingOf(
                                        context,
                                      ).bottom,
                                    ),
                                    sliver: SliverCommentList(
                                      artists: artists,
                                      media:
                                          post?.sample ??
                                          post?.preview ??
                                          post?.file,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class PostedCommentReveal extends StatefulWidget {
  const PostedCommentReveal({
    super.key,
    required this.comments,
    required this.child,
  });

  final List<Comment>? comments;
  final Widget child;

  @override
  State<PostedCommentReveal> createState() => _PostedCommentRevealState();
}

class _PostedCommentRevealState extends State<PostedCommentReveal> {
  int? revealed;

  Future<void> _reveal({required bool first}) async {
    final ScrollController scroll = PrimaryScrollController.of(context);
    if (!scroll.hasClients) return;
    final ScrollPosition position = scroll.position;
    for (int i = 0; i < 3 && mounted; i++) {
      final double target = first ? 0 : position.maxScrollExtent;
      if ((position.pixels - target).abs() < 1) return;
      await position.animateTo(
        target,
        duration: longDuration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final int? posted = context.watch<PostedComment?>()?.value;
    final int index = widget.comments?.indexWhere((e) => e.id == posted) ?? -1;
    if (posted != null && posted != revealed && index != -1) {
      revealed = posted;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _reveal(first: index == 0),
      );
    }
    return widget.child;
  }
}
