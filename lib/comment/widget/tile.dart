import 'package:e1547/client/client.dart';
import 'package:e1547/comment/comment.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/ticket/ticket.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const double commentAvatarSize = 32;

String commentAge(DateTime created, {DateTime? now}) {
  final DateTime current = now ?? DateTime.now();
  if (current.difference(created).inDays < 7) {
    return DateFormatting.age(created, now: current);
  }
  return DateFormatting.day(created);
}

String commentMeta(
  Comment comment, {
  String? username,
  List<String> artists = const [],
  DateTime? now,
}) => [
  commentAge(comment.createdAt, now: now),
  if (comment.updatedAt.isAfter(comment.createdAt)) 'edited',
  if (comment.hidden) 'hidden',
  if (username != null && comment.creatorName == username)
    'you'
  else if (artists.contains(comment.creatorName))
    'artist',
].join(' · ');

class CommentTile extends StatelessWidget {
  const CommentTile({
    super.key,
    required this.comment,
    this.hasActions = true,
    this.artists = const [],
    this.media,
  });

  final Comment comment;
  final bool hasActions;
  final List<String> artists;
  final String? media;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final Color dim = dimTextColor(context);
    void openUser() => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => UserLoadingPage(comment.creatorId),
      ),
    );
    final bool posted = context.watch<PostedComment?>()?.value == comment.id;
    return Ink(
      color: posted
          ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06)
          : null,
      child: InkWell(
        onLongPress: hasActions
            ? () => showCommentSheet(context, comment: comment)
            : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              UserSummaryAvatar(
                userId: comment.creatorId,
                media: media,
                radius: commentAvatarSize / 2,
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                onTap: openUser,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Row(
                      spacing: 6,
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
                        Flexible(
                          child: Text(
                            commentMeta(
                              comment,
                              username: client.identity.username,
                              artists: artists,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: dim),
                          ),
                        ),
                      ],
                    ),
                    DefaultTextStyle.merge(
                      style: const TextStyle(fontSize: 15),
                      child: DText(comment.body, selectable: false),
                    ),
                    CommentWarnings(comment: comment),
                    if (hasActions) CommentActions(comment: comment),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommentActions extends StatelessWidget {
  const CommentActions({super.key, required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final Color dim = dimTextColor(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      spacing: 2,
      children: [
        IconButton(
          tooltip: 'More',
          onPressed: () => showCommentSheet(context, comment: comment),
          icon: Icon(Icons.more_horiz, color: dim),
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          padding: EdgeInsets.zero,
        ),
        if (client.hasLogin)
          TextButton(
            onPressed: () => replyComment(context: context, comment: comment),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              foregroundColor: dim,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: const Text('Reply'),
          ),
        CommentVotes(comment: comment),
      ],
    );
  }
}

class CommentVotes extends StatelessWidget {
  const CommentVotes({super.key, required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool own = client.identity.username == comment.creatorName;
    return MutationBuilder(
      mutation: client.comments.useVote(id: comment.id),
      builder: (context, state, mutate) {
        Future<bool> Function(bool)? vote(bool upvote) =>
            client.hasLogin && !own && !state.isLoading
            ? (isVoted) async {
                if ((await mutate((
                  upvote: upvote,
                  replace: !isVoted,
                ))).isError) {
                  messenger.showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 1),
                      content: Text(
                        'Failed to ${upvote ? 'upvote' : 'downvote'} '
                        'comment #${comment.id}',
                      ),
                    ),
                  );
                  return isVoted;
                }
                return !isVoted;
              }
            : null;
        return VoteDisplay(
          padding: EdgeInsets.zero,
          score: comment.score,
          vote: comment.vote,
          onUpvote: vote(true),
          onDownvote: vote(false),
        );
      },
    );
  }
}

class CommentWarnings extends StatelessWidget {
  const CommentWarnings({super.key, required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final WarningType? warning = comment.warning;
    if (warning == null) return const SizedBox.shrink();
    return Row(
      spacing: 8,
      children: [
        Icon(
          Icons.warning_amber,
          size: 16,
          color: Theme.of(context).colorScheme.error,
        ),
        Flexible(
          child: Text(
            warning.message,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> showCommentSheet(
  BuildContext context, {
  required Comment comment,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: AppStyle.of(context).well,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(AppStyle.of(context).largeRadius),
    ),
  ),
  builder: (sheet) => CommentSheet(comment: comment, parent: context),
);

class CommentSheet extends StatelessWidget {
  const CommentSheet({super.key, required this.comment, required this.parent});

  final Comment comment;
  final BuildContext parent;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String link = '${client.identity.host}/comments/${comment.id}';
    final bool own = client.identity.username == comment.creatorName;
    void then(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    void copied(String text, String message) {
      Clipboard.setData(ClipboardData(text: text));
      ScaffoldMessenger.of(parent).showSnackBar(
        SnackBar(duration: const Duration(seconds: 1), content: Text(message)),
      );
    }

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetGrip(padding: EdgeInsets.all(12)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text.rich(
                  TextSpan(
                    text: comment.creatorName,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                    children: [
                      TextSpan(
                        text:
                            ' · ${commentAge(comment.createdAt)} · #${comment.id}',
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          color: dimTextColor(context),
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
                Text(
                  commentPreviewText(comment.body),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: dimTextColor(context)),
                ),
              ],
            ),
          ),
          if (client.hasLogin)
            SheetAction(
              icon: Icons.format_quote,
              title: 'Reply with quote',
              onTap: () =>
                  then(() => replyComment(context: parent, comment: comment)),
            ),
          if (own)
            SheetAction(
              icon: Icons.edit,
              title: 'Edit',
              onTap: () =>
                  then(() => editComment(context: parent, comment: comment)),
            ),
          SheetAction(
            icon: Icons.content_copy,
            title: 'Copy text',
            onTap: () =>
                then(() => copied(comment.body, 'Copied the comment text')),
          ),
          SheetAction(
            icon: Icons.link,
            title: 'Copy link',
            subtitle: linkToDisplay(link),
            onTap: () => then(() => copied(link, 'Copied the comment link')),
          ),
          SheetAction(
            icon: Icons.person,
            title: 'View ${comment.creatorName}',
            onTap: () => then(
              () => Navigator.of(parent).push(
                MaterialPageRoute(
                  builder: (context) => UserLoadingPage(comment.creatorId),
                ),
              ),
            ),
          ),
          if (client.hasLogin && !own)
            SheetAction(
              icon: Icons.flag,
              title: 'Report',
              onTap: () => then(
                () => Navigator.of(parent).push(
                  MaterialPageRoute(
                    builder: (context) => CommentReportScreen(comment: comment),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
