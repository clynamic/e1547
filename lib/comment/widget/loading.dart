import 'package:e1547/client/client.dart';
import 'package:e1547/comment/comment.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class CommentLoadingPage extends StatelessWidget {
  const CommentLoadingPage(this.id, {super.key});

  final int id;

  @override
  Widget build(BuildContext context) {
    final client = context.watch<Client>();
    final Query<Comment> query = client.comments.useGet(id: id);
    return QueryBuilder(
      query: query,
      builder: (context, state) => switch (state.data) {
        final Comment comment => PostCommentsPage(postId: comment.postId),
        null when state.isError => LargeTitleFailure(
          title: 'Comment #$id',
          error: state.error,
          onRetry: query.invalidate,
          notFound: 'There is no such comment',
        ),
        null => SkeletonPage(
          child: PostCommentsPage(postId: const CommentGhost().postId),
        ),
      },
    );
  }
}
