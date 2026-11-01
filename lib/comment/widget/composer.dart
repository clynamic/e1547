import 'package:e1547/client/client.dart';
import 'package:e1547/comment/comment.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/traits/traits.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';

const double commentComposerBarHeight = 64;
const double commentComposerToolsHeight = 52;

String commentComposerTitle({Comment? replyTo, Comment? editing}) =>
    switch ((replyTo, editing)) {
      (_, _?) => 'Edit comment',
      (final replyTo?, _) => 'Reply to ${replyTo.creatorName}',
      _ => 'Comment',
    };

String commentComposerSubtitle(Post? post, int postId) {
  final List<String> artists = filterArtists(post?.tags['artist'] ?? const []);
  if (artists.isEmpty) return 'On post #$postId';
  return 'On a post by ${artists.first}';
}

class CommentComposerPage extends StatefulWidget {
  const CommentComposerPage({
    super.key,
    required this.postId,
    this.replyTo,
    this.editing,
  });

  final int postId;
  final Comment? replyTo;
  final Comment? editing;

  @override
  State<CommentComposerPage> createState() => _CommentComposerPageState();
}

class _CommentComposerPageState extends State<CommentComposerPage> {
  late final DTextEditingController controller = DTextEditingController(
    text: widget.editing?.body,
  );
  final FocusNode focus = FocusNode();
  late bool quoting = widget.replyTo != null;
  bool previewing = false;
  bool sending = false;
  bool done = false;

  String get initial => widget.editing?.body ?? '';

  bool get dirty =>
      controller.text.trim().isNotEmpty && controller.text != initial;

  String get body =>
      [if (quoting) commentQuote(widget.replyTo!), controller.text].join();

  @override
  void dispose() {
    controller.dispose();
    focus.dispose();
    super.dispose();
  }

  void _preview() {
    setState(() => previewing = !previewing);
    if (previewing) {
      focus.unfocus();
    } else {
      focus.requestFocus();
    }
  }

  void _format(String start, String end, {bool past = false}) {
    if (previewing) setState(() => previewing = false);
    controller.enclose(start, end, past: past);
    focus.requestFocus();
  }

  Future<void> _post() async {
    final Client client = context.read<Client>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    setState(() => sending = true);
    final MutationState<Object?> result;
    if (widget.editing case final editing?) {
      result = await client.comments
          .useUpdate(id: editing.id, postId: widget.postId)
          .mutate(body);
    } else {
      result = await client.comments
          .useCreate(postId: widget.postId)
          .mutate(body);
    }
    if (!mounted) return;
    if (result is MutationError) {
      setState(() => sending = false);
      messenger.showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 1),
          content: Text('Failed to post comment'),
        ),
      );
      return;
    }
    setState(() => done = true);
    navigator.pop(result.data is Comment ? result.data : null);
  }

  Future<void> _leave() async {
    if (await confirmThrowAwayComment(context) && mounted) {
      setState(() => done = true);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return NavBarCovered(
      child: QueryBuilder(
        query: client.posts.useGet(id: widget.postId),
        builder: (context, state) => AnimatedBuilder(
          animation: controller,
          builder: (context, child) => PopScope(
            canPop: done || !dirty,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) _leave();
            },
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CommentComposerBar(
                    post: state.data,
                    title: commentComposerTitle(
                      replyTo: widget.replyTo,
                      editing: widget.editing,
                    ),
                    subtitle: commentComposerSubtitle(
                      state.data,
                      widget.postId,
                    ),
                    action: widget.editing == null ? 'Post' : 'Save',
                    onAction:
                        !sending &&
                            controller.text.trim().isNotEmpty &&
                            controller.text != initial
                        ? _post
                        : null,
                  ),
                  Expanded(
                    child: previewing
                        ? CommentComposerPreview(body: body)
                        : GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: focus.requestFocus,
                            child: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                if (quoting)
                                  CommentQuoteCard(
                                    comment: widget.replyTo!,
                                    onRemove: () =>
                                        setState(() => quoting = false),
                                  ),
                                TextField(
                                  controller: controller,
                                  focusNode: focus,
                                  autofocus: true,
                                  maxLines: null,
                                  keyboardType: TextInputType.multiline,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 24 / 16,
                                  ),
                                  decoration: InputDecoration.collapsed(
                                    hintText: 'Write a comment',
                                    hintStyle: TextStyle(
                                      color: dimTextColor(
                                        context,
                                        lowTextOpacity,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  CommentComposerTools(
                    previewing: previewing,
                    onFormat: _format,
                    onPreview: _preview,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CommentComposerBar extends StatelessWidget {
  const CommentComposerBar({
    super.key,
    required this.post,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onAction,
  });

  final Post? post;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppStyle.of(context).line)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: SizedBox(
          height: commentComposerBarHeight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 8, 0),
            child: Row(
              spacing: 8,
              children: [
                IconButton(
                  tooltip: 'Close',
                  onPressed: Navigator.of(context).maybePop,
                  icon: const Icon(Icons.close),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(
                    AppStyle.of(context).smallRadius,
                  ),
                  child: SizedBox.square(
                    dimension: 36,
                    child: ColoredBox(
                      color: AppStyle.of(context).skeleton,
                      child: switch (post) {
                        final post? => PostImageWidget(
                          post: post,
                          size: PostImageSize.preview,
                          fit: BoxFit.cover,
                          showProgress: false,
                          withLowRes: false,
                        ),
                        null => null,
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: dimTextColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppStyle.of(context).smallRadius,
                      ),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: Text(action),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CommentQuoteCard extends StatelessWidget {
  const CommentQuoteCard({
    super.key,
    required this.comment,
    required this.onRemove,
  });

  final Comment comment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final Color dim = dimTextColor(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: ColoredBox(
          color: AppStyle.of(context).well,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 3,
                  child: ColoredBox(color: AppStyle.of(context).outline),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(9, 10, 0, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          'Quoting ${comment.creatorName}',
                          style: TextStyle(fontSize: 12, color: dim),
                        ),
                        Text(
                          commentPreviewText(comment.body),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            color: dim,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.topCenter,
                  child: IconButton(
                    tooltip: 'Remove quote',
                    onPressed: onRemove,
                    icon: Icon(
                      Icons.close,
                      size: 20,
                      color: dimTextColor(context, lowTextOpacity),
                    ),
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

class CommentComposerPreview extends StatelessWidget {
  const CommentComposerPreview({super.key, required this.body});

  final String body;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppStyle.of(context).well,
            borderRadius: BorderRadius.circular(
              AppStyle.of(context).largeRadius,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    ValueListenableBuilder<Traits>(
                      valueListenable: client.traits,
                      builder: (context, traits, child) => Avatar(
                        traits.avatar,
                        radius: 12,
                        borderRadius: BorderRadius.circular(
                          AppStyle.of(context).smallRadius,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          text: client.identity.username,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                          children: [
                            TextSpan(
                              text: ' · now',
                              style: TextStyle(
                                fontWeight: FontWeight.w400,
                                color: dimTextColor(context),
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                DefaultTextStyle.merge(
                  style: const TextStyle(fontSize: 15, height: 22 / 15),
                  child: DText(body, selectable: false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

typedef CommentFormat = void Function(String start, String end, {bool past});

class CommentComposerTools extends StatelessWidget {
  const CommentComposerTools({
    super.key,
    required this.previewing,
    required this.onFormat,
    required this.onPreview,
  });

  final bool previewing;
  final CommentFormat onFormat;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color dim = dimTextColor(context);
    Widget tool(String tooltip, IconData icon, VoidCallback onPressed) =>
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 22, color: dim),
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          padding: EdgeInsets.zero,
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppStyle.of(context).well,
        border: Border(top: BorderSide(color: AppStyle.of(context).line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: commentComposerToolsHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                tool('Bold', Icons.format_bold, () => onFormat('[b]', '[/b]')),
                tool(
                  'Italic',
                  Icons.format_italic,
                  () => onFormat('[i]', '[/i]'),
                ),
                tool(
                  'Quote',
                  Icons.format_quote,
                  () => onFormat('[quote]', '[/quote]'),
                ),
                tool(
                  'Spoiler',
                  Icons.visibility_off,
                  () => onFormat('[spoiler]', '[/spoiler]'),
                ),
                tool('Link', Icons.link, () => onFormat('"', '":', past: true)),
                tool(
                  'Wiki link',
                  Icons.local_offer,
                  () => onFormat('[[', ']]'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onPreview,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    foregroundColor: previewing
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                    backgroundColor: previewing
                        ? theme.colorScheme.primary.withValues(alpha: 0.14)
                        : null,
                    side: previewing
                        ? BorderSide(color: theme.colorScheme.primary)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppStyle.of(context).smallRadius,
                      ),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Text('Preview'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmThrowAwayComment(BuildContext context) async =>
    await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppStyle.of(context).well,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppStyle.of(context).largeRadius),
        ),
      ),
      builder: (context) => const ThrowAwayCommentSheet(),
    ) ??
    false;

class ThrowAwayCommentSheet extends StatelessWidget {
  const ThrowAwayCommentSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final OutlinedBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
    );
    const TextStyle label = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetGrip(padding: EdgeInsets.fromLTRB(0, 12, 0, 14)),
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text(
                'Throw this comment away?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text(
                'It is not kept anywhere once you leave.',
                style: TextStyle(fontSize: 14, color: dimTextColor(context)),
              ),
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: shape,
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(color: AppStyle.of(context).outline),
                      textStyle: label,
                    ),
                    child: const Text('Throw away'),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: shape,
                      textStyle: label,
                    ),
                    child: const Text('Keep writing'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
