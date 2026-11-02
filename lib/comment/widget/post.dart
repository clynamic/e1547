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
              ChangeNotifierProvider<OrderPicking>(
                create: (_) => OrderPicking(),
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
                final OrderPicking picking = context.watch<OrderPicking>();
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
                                TitleOrderAction(
                                  label: commentOrderName(order),
                                  picking: picking,
                                ),
                                if (client.hasLogin)
                                  TitleAction(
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
                                SliverOrderSegments<CommentOrder>(
                                  open: picking.value,
                                  values: const [
                                    CommentOrder.oldest,
                                    CommentOrder.newest,
                                  ],
                                  label: commentOrderName,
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
