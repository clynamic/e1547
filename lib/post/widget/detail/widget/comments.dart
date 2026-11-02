import 'dart:math';

import 'package:e1547/client/client.dart';
import 'package:e1547/comment/comment.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';

const int commentPreviewCount = 5;

void openPostComments(BuildContext context, Post post) =>
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PostCommentsPage(postId: post.id),
      ),
    );

class PostCommentsSection extends StatelessWidget {
  const PostCommentsSection({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    if (isSkeleton(context)) {
      return const PostSectionBorder(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: PostSectionTitle(label: 'Comments'),
        ),
      );
    }
    if (post.commentCount <= 0) return const SizedBox.shrink();
    final Client client = context.watch<Client>();
    void open() => openPostComments(context, post);
    return FilterControllerProvider<CommentFilter, Comment>(
      create: (_) => CommentFilter(client),
      keys: (_) => [client],
      child: Builder(
        builder: (context) {
          final CommentFilter filter = context.watch<CommentFilter>();
          final InfiniteQuery<List<int>, int> query = client.comments.usePage(
            query: {
              ...CommentParams(
                postId: post.id,
                groupBy: CommentGroupBy.comment,
              ).toQuery(),
              'limit': '$commentPreviewCount',
            },
          );
          return QueryBuilder(
            query: query,
            builder: (context, state) {
              final List<Comment> newest = [
                for (final int id in state.data?.pages.firstOrNull ?? const [])
                  ?client.comments.commentCache.get(id),
              ].where(filter.filter).toList();
              final Comment? latest = newest.firstOrNull;
              return PostDetailSection(
                section: PostSection.comments,
                label: 'Comments',
                count: post.commentCount,
                summary: latest == null
                    ? ''
                    : [
                        latest.creatorName,
                        commentPreviewText(latest.body),
                        DateFormatting.age(latest.createdAt),
                      ].join(' · '),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedSize(
                      duration: standardDuration,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          if (state.data == null && state.isError)
                            Row(
                              spacing: 12,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Comments did not load.',
                                    style: TextStyle(
                                      color: dimTextColor(context),
                                    ),
                                  ),
                                ),
                                RetryButton(onPressed: query.refetch),
                              ],
                            )
                          else if (state.data == null)
                            Skeletonizer(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 14,
                                children: [
                                  for (final Comment comment in [
                                    for (
                                      int i = 0;
                                      i <
                                          min(
                                            post.commentCount,
                                            commentPreviewCount,
                                          );
                                      i++
                                    )
                                      CommentGhost(i),
                                  ])
                                    PostCommentPreview(
                                      comment: comment,
                                      onTap: () {},
                                    ),
                                ],
                              ),
                            )
                          else
                            for (final Comment comment in newest.reversed)
                              PostCommentPreview(
                                comment: comment,
                                media: post.sample ?? post.preview ?? post.file,
                                onTap: open,
                              ),
                        ],
                      ),
                    ),
                    if (post.commentCount > commentPreviewCount)
                      PostSectionLink(
                        label: 'All ${post.commentCount} comments',
                        onTap: open,
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

const double commentPreviewAvatar = 14;

const double commentPreviewLine = 20;

class PostCommentPreview extends StatelessWidget {
  const PostCommentPreview({
    super.key,
    required this.comment,
    required this.onTap,
    this.media,
  });

  final Comment comment;
  final VoidCallback onTap;
  final String? media;

  @override
  Widget build(BuildContext context) {
    final Color dim = dimTextColor(context);
    void openUser() => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => UserLoadingPage(comment.creatorId),
      ),
    );
    return InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          UserSummaryAvatar(
            userId: comment.creatorId,
            media: media,
            radius: commentPreviewAvatar,
            borderRadius: BorderRadius.circular(
              AppStyle.of(context).smallRadius,
            ),
            onTap: openUser,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: openUser,
                        child: Text(
                          comment.creatorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      [
                        '',
                        DateFormatting.age(comment.createdAt),
                        if (comment.score > 0) '▲ ${comment.score}',
                      ].join(' · '),
                      maxLines: 1,
                      style: TextStyle(fontSize: 13, color: dim),
                    ),
                  ],
                ),
                Text(
                  commentPreviewText(comment.body),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    height: commentPreviewLine / 14,
                    color: dimTextColor(context, highTextOpacity),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
