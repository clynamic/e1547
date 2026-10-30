import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double postToolbarClearance = 100;
const double postToolbarFadeHeight = 64;

class PostToolbar extends StatelessWidget {
  const PostToolbar({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool left = Handedness.of(context) == Handedness.left;
    final BoxDecoration raised = BoxDecoration(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(AppStyle.of(context).largeRadius),
      boxShadow: const [floatingShadow],
    );
    Widget action(
      IconData icon,
      String tooltip,
      VoidCallback? onPressed, {
      int? count,
    }) => SizedBox.square(
      dimension: 48,
      child: Stack(
        children: [
          Positioned.fill(
            child: IconButton(
              tooltip: tooltip,
              icon: Icon(icon),
              onPressed: onPressed,
            ),
          ),
          if (count case final count? when count > 0)
            Positioned(
              top: 6,
              right: 4,
              child: IgnorePointer(child: PostToolbarCount(count: count)),
            ),
        ],
      ),
    );
    final List<Widget> actions = [
      action(
        Icons.comment,
        'Comments',
        () => openPostComments(context, post),
        count: post.commentCount,
      ),
      ShareAnchor(
        builder: (context) => action(
          Icons.share,
          'Share',
          () => Share.text(context, context.read<Client>().withHost(post.link)),
        ),
      ),
      if (post.file != null)
        action(
          Icons.file_download,
          'Download',
          () => postDownloadingNotification(context, {post}),
        ),
      PopupMenuButton<VoidCallback>(
        tooltip: 'More',
        position: PopupMenuPosition.over,
        useRootNavigator: true,
        icon: const Icon(Icons.more_horiz),
        onSelected: (value) => value(),
        itemBuilder: (context) => [
          ...postMenuUserActions(context, post),
          postBrowseAction(context, post),
        ],
      ),
    ];
    final List<Widget> row = [
      DecoratedBox(
        decoration: raised,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: left ? actions : actions.reversed.toList(),
            ),
          ),
        ),
      ),
      if (context.read<Client>().hasLogin)
        Padding(
          padding: EdgeInsets.only(left: left ? 0 : 12, right: left ? 12 : 0),
          child: DecoratedBox(
            decoration: raised,
            child: SizedBox.square(
              dimension: 56,
              child: Center(child: FavoriteButton(post: post, size: 24)),
            ),
          ),
        ),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        mainAxisAlignment: left
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: left ? row.reversed.toList() : row,
      ),
    );
  }
}

class PostToolbarCount extends StatelessWidget {
  const PostToolbarCount({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dimTextColor(context, highTextOpacity),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: theme.scaffoldBackgroundColor,
        ),
      ),
    );
  }
}
