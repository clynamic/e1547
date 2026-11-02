import 'package:e1547/client/client.dart';
import 'package:e1547/comment/comment.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/ticket/ticket.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

String replyMeta(Reply reply, {DateTime? now}) => [
  commentAge(reply.createdAt, now: now),
  if (reply.updatedAt.difference(reply.createdAt).inMinutes >= 1) 'edited',
  if (reply.hidden) 'hidden',
].join(' · ');

class ReplyRow extends StatelessWidget {
  const ReplyRow({super.key, required this.reply, this.opening = false});

  final Reply reply;
  final bool opening;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final ThemeData theme = Theme.of(context);
    final Color dim = dimTextColor(context);
    void openUser() => Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => UserLoadingPage(reply.creatorId)),
    );
    final WarningType? warning = reply.warning;
    return InkWell(
      onLongPress: () => showReplySheet(context, reply: reply),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppStyle.of(context).line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            UserSummaryAvatar(
              userId: reply.creatorId,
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
                  Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          child: GestureDetector(
                            onTap: openUser,
                            child: Text(
                              reply.creator,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        TextSpan(
                          text: '  ${replyMeta(reply)}',
                          style: TextStyle(color: dim),
                        ),
                        if (opening)
                          TextSpan(
                            text: ' · started this',
                            style: TextStyle(color: theme.colorScheme.primary),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  DefaultTextStyle.merge(
                    style: const TextStyle(fontSize: 15),
                    child: DText(reply.body, selectable: false),
                  ),
                  if (warning != null)
                    Row(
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
                    ),
                  Skeleton.ignore(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 2,
                      children: [
                        IconButton(
                          tooltip: 'More',
                          onPressed: () =>
                              showReplySheet(context, reply: reply),
                          icon: Icon(Icons.more_horiz, color: dim),
                          constraints: const BoxConstraints.tightFor(
                            width: 36,
                            height: 36,
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        if (client.hasLogin)
                          TextButton(
                            onPressed: () =>
                                quoteReply(context: context, reply: reply),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              foregroundColor: dim,
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            child: const Text('Reply'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showReplySheet(BuildContext context, {required Reply reply}) =>
    showAppSheet<void>(
      context,
      builder: (sheet) => ReplySheet(reply: reply, parent: context),
    );

class ReplySheet extends StatelessWidget {
  const ReplySheet({super.key, required this.reply, required this.parent});

  final Reply reply;
  final BuildContext parent;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String link = '${client.identity.host}/forum_posts/${reply.id}';
    final bool own = client.identity.username == reply.creator;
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
                    text: reply.creator,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                    children: [
                      TextSpan(
                        text:
                            ' · ${commentAge(reply.createdAt)} · #${reply.id}',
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
                  commentPreviewText(reply.body),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: dimTextColor(context)),
                ),
              ],
            ),
          ),
          if (own)
            SheetAction(
              icon: Icons.edit,
              title: 'Edit',
              onTap: () => then(() => editReply(context: parent, reply: reply)),
            ),
          SheetAction(
            icon: Icons.content_copy,
            title: 'Copy text',
            onTap: () =>
                then(() => copied(reply.body, 'Copied the reply text')),
          ),
          SheetAction(
            icon: Icons.link,
            title: 'Copy link',
            subtitle: linkToDisplay(link),
            onTap: () => then(() => copied(link, 'Copied the reply link')),
          ),
          SheetAction(
            icon: Icons.person,
            title: 'View ${reply.creator}',
            onTap: () => then(
              () => Navigator.of(parent).push(
                MaterialPageRoute(
                  builder: (context) => UserLoadingPage(reply.creatorId),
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
                    builder: (context) => ReplyReportScreen(reply: reply),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
