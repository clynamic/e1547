import 'package:collection/collection.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/traits/traits.dart';
import 'package:e1547/wiki/wiki.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smooth_sheets/smooth_sheets.dart';

enum TagStatus {
  blacklisted(Icons.block),
  subscribed(Icons.notifications),
  saved(Icons.bookmark);

  const TagStatus(this.icon);

  final IconData icon;
}

TagStatus? tagStatusOf(
  String tag, {
  required Iterable<Follow> follows,
  required List<String> denylist,
}) {
  if (denylist.contains(tag)) return TagStatus.blacklisted;
  final Follow? follow = follows.firstWhereOrNull(
    (e) => e.tags.toLowerCase() == tag.toLowerCase(),
  );
  if (follow == null) return null;
  return follow.isTracked ? TagStatus.subscribed : TagStatus.saved;
}

bool tagHasStatus(String tag) =>
    splitMeta(tag) == null && !wikiMetaTags.any(tag.startsWith);

bool tagHasWiki(String tag) => splitMeta(tag) == null;

String tagSheetFacts(TagPreview? preview) {
  final TagCategory? category = TagCategory.byId(preview?.category);
  final int? count = preview?.postCount;
  return [
    if (category != null)
      '${category.name[0].toUpperCase()}${category.name.substring(1)}',
    if (count != null)
      '${NumberFormat.compact().format(count)} ${count == 1 ? 'post' : 'posts'}',
  ].join(' · ');
}

String? tagTimelineWords(Follow follow) {
  final int unseen = follow.unseen ?? 0;
  if (unseen <= 0) return null;
  return '$unseen new ${unseen == 1 ? 'post' : 'posts'} in your Timeline';
}

String? tagHiddenWords(int? hidden) {
  if (hidden == null || hidden <= 0) return null;
  return 'Hides $hidden ${hidden == 1 ? 'post' : 'posts'} in this search.';
}

Future<void> showTagSheet(BuildContext context, {required String tag}) {
  final PostParamsController? params = context.read<PostParamsController?>();
  final PostFilter? filter = context.read<PostFilter?>();
  final NavigatorState page = Navigator.of(context);
  return Navigator.of(context, rootNavigator: true).push(
    ModalSheetRoute<void>(
      swipeDismissible: true,
      viewportBuilder: (context, child) => SheetViewport(
        padding: EdgeInsets.only(top: MediaQuery.viewPaddingOf(context).top),
        child: child,
      ),
      builder: (sheet) => Sheet(
        initialOffset: const SheetOffset.proportionalToViewport(0.5),
        snapGrid: const SheetSnapGrid(
          snaps: [SheetOffset.proportionalToViewport(0.5), SheetOffset(1)],
        ),
        scrollConfiguration: const SheetScrollConfiguration(),
        decoration: SheetDecorationBuilder(
          size: SheetSize.fit,
          builder: (context, child) => Material(
            color: AppStyle.of(context).well,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppStyle.of(context).largeRadius),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        ),
        child: TagSheet(
          tag: tag,
          params: params,
          filter: filter,
          onOpen: (tags) {
            Navigator.of(sheet).pop();
            page.push(
              MaterialPageRoute(
                builder: (context) => PostsPage(params: PostParams(tags: tags)),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class TagSheet extends StatelessWidget {
  const TagSheet({
    super.key,
    required this.tag,
    required this.onOpen,
    this.params,
    this.filter,
  });

  final String tag;
  final PostParamsController? params;
  final PostFilter? filter;
  final ValueSetter<String> onOpen;

  @override
  Widget build(BuildContext context) => TagPreviewBuilder(
    terms: [tag],
    builder: (context, previews) {
      final TagPreview? preview = previews.of(tag);
      return ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          const SheetGrip(padding: EdgeInsets.fromLTRB(0, 10, 0, 6)),
          TagSheetHeader(tag: tag, preview: preview),
          if (tagHasStatus(tag))
            TagStatusControls(
              tag: tag,
              hidden: filter?.blockedCountsByEntry[tag],
            ),
          TagSheetActions(tag: tag, params: params, onOpen: onOpen),
          if (tagHasWiki(tag)) TagSheetWiki(tag: tag, preview: preview),
        ],
      );
    },
  );
}

class TagSheetHeader extends StatelessWidget {
  const TagSheetHeader({super.key, required this.tag, required this.preview});

  final String tag;
  final TagPreview? preview;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String facts = tagSheetFacts(preview);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 2,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Container(
                width: 3,
                height: 22,
                decoration: BoxDecoration(
                  color: tagMarkColor(theme, tag, preview: preview),
                  borderRadius: BorderRadius.circular(
                    AppStyle.of(context).markRadius,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  tagToName(tag),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (facts.isNotEmpty)
            Text(
              facts,
              style: TextStyle(fontSize: 13, color: dimTextColor(context)),
            ),
        ],
      ),
    );
  }
}

class TagStatusControls extends StatelessWidget {
  const TagStatusControls({super.key, required this.tag, this.hidden});

  final String tag;
  final int? hidden;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    final OutlinedBorder square = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
    );
    const TextStyle label = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );
    return QueryBuilder(
      query: client.follows.useAll(query: FollowsQuery(tags: tag).toQuery()),
      builder: (context, state) => ValueListenableBuilder<Traits>(
        valueListenable: client.traits,
        builder: (context, traits, child) {
          final Follow? follow = state.data?.firstWhereOrNull(
            (e) => e.tags.toLowerCase() == tag.toLowerCase(),
          );
          final bool subscribed = follow != null && follow.isTracked;
          final bool notifying = follow?.type == FollowType.notify;
          final bool blacklisted = traits.denylist.contains(tag);

          Future<void> subscribe() async {
            if (follow != null) {
              await client.follows.update(
                id: follow.id,
                type: FollowType.update,
              );
            } else {
              await client.follows.create(tags: tag, type: FollowType.update);
            }
          }

          Future<void> setBlacklisted(bool value) => client.accounts.push(
            traits: traits.copyWith(
              denylist: value
                  ? [...traits.denylist, tag]
                  : traits.denylist.whereNot((e) => e == tag).toList(),
            ),
          );

          final String? note = blacklisted
              ? tagHiddenWords(hidden)
              : subscribed
              ? tagTimelineWords(follow)
              : null;

          final Widget control;
          if (blacklisted) {
            control = SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => setBlacklisted(false),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  shape: square,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.error.withValues(alpha: 0.14),
                  foregroundColor: Theme.of(context).colorScheme.error,
                  textStyle: label,
                ),
                icon: const Icon(Icons.block, size: 18),
                label: const Text('Blacklisted'),
              ),
            );
          } else if (subscribed) {
            control = Row(
              children: [
                if (PlatformCapabilities.hasNotifications)
                  Padding(
                    padding: const EdgeInsets.only(right: 1),
                    child: IconButton(
                      tooltip: notifying ? 'Stop notifying' : 'Notify',
                      onPressed: () => client.follows.update(
                        id: follow.id,
                        type: notifying ? FollowType.update : FollowType.notify,
                      ),
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(40),
                        minimumSize: const Size.square(40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.horizontal(
                            left: Radius.circular(
                              AppStyle.of(context).smallRadius,
                            ),
                          ),
                        ),
                        backgroundColor: notifying
                            ? accent
                            : accent.withValues(alpha: 0.16),
                        foregroundColor: notifying
                            ? theme.colorScheme.onPrimary
                            : accent,
                      ),
                      icon: Icon(
                        notifying
                            ? Icons.notifications_active
                            : Icons.notifications,
                        size: 18,
                      ),
                    ),
                  ),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => client.follows.delete(follow.id),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: PlatformCapabilities.hasNotifications
                            ? BorderRadius.horizontal(
                                right: Radius.circular(
                                  AppStyle.of(context).smallRadius,
                                ),
                              )
                            : BorderRadius.circular(
                                AppStyle.of(context).smallRadius,
                              ),
                      ),
                      textStyle: label,
                    ),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Subscribed'),
                  ),
                ),
              ],
            );
          } else {
            control = Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () => setBlacklisted(true),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    shape: square,
                    foregroundColor: dimTextColor(context),
                    textStyle: label,
                  ),
                  icon: const Icon(Icons.block, size: 18),
                  label: const Text('Blacklist'),
                ),
                OutlinedButton.icon(
                  onPressed: subscribe,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    shape: square,
                    foregroundColor: accent,
                    side: BorderSide(color: accent),
                    textStyle: label,
                  ),
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Subscribe'),
                ),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                control,
                if (note != null)
                  Text(
                    note,
                    style: TextStyle(
                      fontSize: 12,
                      color: dimTextColor(context),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class TagSheetActions extends StatelessWidget {
  const TagSheetActions({
    super.key,
    required this.tag,
    required this.params,
    required this.onOpen,
  });

  final String tag;
  final PostParamsController? params;
  final ValueSetter<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PostParamsController? params = this.params;
    final bool searchable =
        params != null && params.canSearch && !tag.contains(' ');
    String changed(void Function(TagMap tags) change) {
      final TagMap tags = TagMap(params?.value.tags);
      change(tags);
      return tags.toString();
    }

    Widget tile(String label, IconData icon, VoidCallback onTap) => Expanded(
      child: Material(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Icon(icon, size: 20),
                Text(label, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppStyle.of(context).line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Row(
          spacing: 6,
          children: [
            tile('Search', Icons.search, () => onOpen(tag)),
            if (searchable && params.hasTag(tag))
              tile(
                'Remove',
                Icons.search_off,
                () => onOpen(changed((tags) => tags.remove(tag))),
              )
            else if (searchable) ...[
              tile(
                'Add',
                Icons.add,
                () => onOpen(changed((tags) => tags.add(tag))),
              ),
              tile(
                'Exclude',
                Icons.remove,
                () => onOpen(changed((tags) => tags.add('-$tag'))),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class TagSheetWiki extends StatelessWidget {
  const TagSheetWiki({super.key, required this.tag, required this.preview});

  final String tag;
  final TagPreview? preview;

  @override
  Widget build(BuildContext context) {
    final TextStyle caps = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.4,
      color: dimTextColor(context),
    );
    return QueryBuilder(
      query: context.watch<Client>().wikis.useGetByTitle(title: tag),
      builder: (context, state) {
        final Wiki? wiki = state.data;
        final List<String> implies = preview?.implies ?? const [];
        final List<String> names = wiki?.otherNames ?? const [];
        if (wiki == null && !state.isLoading && implies.isEmpty) {
          return const SizedBox.shrink();
        }
        Widget chips(String title, List<String> tags) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(title, style: caps.copyWith(fontSize: 12)),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final String name in tags)
                  QueryChip(
                    term: name,
                    selected: false,
                    dense: true,
                    onTap: () => showTagSheet(context, tag: name),
                  ),
              ],
            ),
          ],
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppStyle.of(context).line)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('WIKI', style: caps),
                ),
                if (wiki != null)
                  DefaultTextStyle.merge(
                    style: const TextStyle(fontSize: 15, height: 23 / 15),
                    child: DText(
                      wiki.body,
                      selectable: false,
                      labelHeaders: true,
                    ),
                  )
                else if (state.isLoading)
                  DefaultTextStyle.merge(
                    style: const TextStyle(fontSize: 15, height: 23 / 15),
                    child: Skeletonizer(
                      child: DText(const WikiGhost().body, selectable: false),
                    ),
                  ),
                if (implies.isNotEmpty) chips('IMPLIES', implies),
                if (names.isNotEmpty) chips('OTHER NAMES', names),
              ],
            ),
          ),
        );
      },
    );
  }
}
