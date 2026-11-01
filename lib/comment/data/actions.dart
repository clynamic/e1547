import 'package:e1547/comment/comment.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

String commentPreviewText(String body) => body
    .replaceAll(RegExp(r'\[quote\][\s\S]*?\[/quote\]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String commentQuote(Comment comment) {
  final String body = comment.body
      .replaceFirst(
        RegExp(
          r'\[quote\]"[\S\s]*?":/user(s|/show)/\d* said:[\S\s]*?\[/quote\]',
        ),
        '',
      )
      .trim();
  return '[quote]"${comment.creatorName}":/users/${comment.creatorId} said:\n$body[/quote]\n';
}

class PostedComment extends ValueNotifier<int?> {
  PostedComment() : super(null);
}

Future<Comment?> replyComment({
  required BuildContext context,
  required Comment comment,
}) => writeComment(context: context, postId: comment.postId, replyTo: comment);

Future<Comment?> editComment({
  required BuildContext context,
  required Comment comment,
}) => writeComment(context: context, postId: comment.postId, editing: comment);

Future<Comment?> writeComment({
  required BuildContext context,
  required int postId,
  Comment? replyTo,
  Comment? editing,
}) async {
  final PostedComment? posted = context.read<PostedComment?>();
  final Comment? comment = await Navigator.of(context).push<Comment>(
    MaterialPageRoute(
      builder: (context) => CommentComposerPage(
        postId: postId,
        replyTo: replyTo,
        editing: editing,
      ),
    ),
  );
  if (comment != null) posted?.value = comment.id;
  return comment;
}

extension Transitioning on Comment {
  String get hero => getCommentHero(id);
}

String getCommentHero(int id) => 'comment_$id';
