import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/flag/flag.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:filesize/filesize.dart';
import 'package:flutter/material.dart';

IconData _postUnavailableIcon(BuildContext context) =>
    context.watch<Client>().hasLogin ? Icons.hide_image_outlined : Icons.lock;

const IconData _postDeletedIcon = Icons.delete;

const IconData _postUnsupportedIcon = Icons.open_in_new;

IconData? postFileIcon(BuildContext context, PostSummary post) {
  if (post.isDeleted) return _postDeletedIcon;
  if (post.file == null) return _postUnavailableIcon(context);
  if (post.type == PostType.unsupported) return _postUnsupportedIcon;
  return null;
}

const Map<String, String> postFileKinds = {
  'swf': 'Flash',
  'mp4': 'Video',
  'webm': 'Video',
};

Widget? postImageNotice(BuildContext context, Post post) {
  if (post.file == null) {
    if (post.isDeleted) return PostDeletedNotice(post: post);
    if (!context.watch<Client>().hasLogin) {
      return PostImageMessage(
        icon: _postUnavailableIcon(context),
        title: 'Sign in to see this post',
        detail: const Text('Guests do not get this file.'),
        action: PostImageAction(
          label: 'Sign in',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const IdentitiesPage()),
          ),
        ),
      );
    }
    return PostImageMessage(
      icon: _postUnavailableIcon(context),
      title: 'This file is not available',
    );
  }
  final PostFilter? filter = context.watch<PostFilter?>();
  if (filter != null && filter.denies(post) && !post.isFavorited) {
    return PostImageMessage(
      icon: Icons.block,
      title: 'Hidden by your blacklist',
      detail: Wrap(
        alignment: WrapAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final String entry in filter.entriesFor(post))
            if (!filter.allowedEntries.contains(entry))
              PostBlacklistEntry(entry: entry),
        ],
      ),
      action: PostImageAction(
        icon: Icons.visibility,
        label: 'Show this post',
        onPressed: () => filter.allow(post.id),
      ),
    );
  }
  if (post.type == PostType.unsupported) {
    return PostImageMessage(
      icon: _postUnsupportedIcon,
      title: '${post.ext.toUpperCase()} files do not play here',
      detail: Text(
        [?postFileKinds[post.ext], filesize(post.size, 1)].join(', '),
      ),
      action: PostImageAction(
        icon: Icons.open_in_new,
        label: 'Open in browser',
        onPressed: () => launch(post.file!),
      ),
    );
  }
  return null;
}

class PostImageOverlay extends StatelessWidget {
  const PostImageOverlay({
    super.key,
    required this.post,
    required this.builder,
  });

  final Post post;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) =>
      postImageNotice(context, post) ?? builder(context);
}

class PostImageMessage extends StatelessWidget {
  const PostImageMessage({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.action,
  });

  final IconData icon;
  final String title;
  final Widget? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Icon(icon, size: 40, color: dimTextColor(context)),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          if (detail case final detail?)
            DefaultTextStyle.merge(
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                color: dimTextColor(context),
              ),
              child: detail,
            ),
          ?action,
        ],
      ),
    ),
  );
}

class PostImageAction extends StatelessWidget {
  const PostImageAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: icon != null ? Icon(icon, size: 18) : null,
    label: Text(label),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      foregroundColor: dimTextColor(context, highTextOpacity),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      side: BorderSide(color: AppStyle.of(context).outline),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      ),
    ),
  );
}

class PostBlacklistEntry extends StatelessWidget {
  const PostBlacklistEntry({super.key, required this.entry});

  final String entry;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    decoration: BoxDecoration(
      color: wellColor(Theme.of(context)),
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
    ),
    clipBehavior: Clip.antiAlias,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 3, color: excludedTermColor),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            entry,
            style: TextStyle(
              fontSize: 13,
              color: dimTextColor(context, highTextOpacity),
            ),
          ),
        ),
      ],
    ),
  );
}

class PostDeletedNotice extends StatelessWidget {
  const PostDeletedNotice({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final int? parent = post.relationships.parentId;
    return QueryBuilder(
      query: context.watch<Client>().flags.useDeletion(postId: post.id),
      builder: (context, state) => PostImageMessage(
        icon: _postDeletedIcon,
        title: 'This post was deleted',
        detail: switch (state.data?.firstOrNull?.reason) {
          final String reason when reason.trim().isNotEmpty => DText(reason),
          _ => null,
        },
        action: parent != null
            ? PostImageAction(
                label: 'Open #$parent',
                onPressed: () => pushPostLoadingPage(context, parent),
              )
            : null,
      ),
    );
  }
}

class PostHideAgain extends StatelessWidget {
  const PostHideAgain({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final PostFilter? filter = context.watch<PostFilter?>();
    if (filter == null ||
        !filter.blocks(post) ||
        !filter.allowedPosts.contains(post.id)) {
      return const SizedBox.shrink();
    }
    return Material(
      color: Colors.black.withValues(alpha: 0.54),
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      child: InkWell(
        onTap: () => filter.disallow(post.id),
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: SizedBox(
          height: 24,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(
                  Icons.visibility_off,
                  size: 14,
                  color: Colors.white.withValues(alpha: highTextOpacity),
                ),
                Text(
                  'Hide again',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: highTextOpacity),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
