import 'package:e1547/client/client.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

const int searchSheetEntries = 5;

const double searchSheetLabelWidth = 320;

Future<void> showPostSearchSheet(BuildContext context) =>
    postSearchSheet(context).show(context);

AppSheet<void> postSearchSheet(BuildContext context) {
  final PostParamsController params = context.read<PostParamsController>();
  final PostFilter filter = context.read<PostFilter>();
  final NavigatorState page = Navigator.of(context);
  return floatingSearchSheet(
    builder: (sheetContext) => PostSearchSheet(
      query: params.value.tags ?? '',
      posts: filter.tracked.where(filter.filter).toList(),
      filter: filter,
      onShowHidden: () => showHiddenPostsSheet(context, filter),
      onAllRecent: () {
        Navigator.of(sheetContext).pop();
        page.push(
          MaterialPageRoute(builder: (context) => const HistoriesPage()),
        );
      },
      onOpenPool: (pool) {
        Navigator.of(sheetContext).pop();
        openPool(page.context, pool);
      },
      onSubmit: (value) {
        final String tags = TagMap(value).toString();
        if (tags == TagMap(params.value.tags).toString()) return;
        page.push(
          MaterialPageRoute(
            builder: (context) => PostsPage(params: PostParams(tags: tags)),
          ),
        );
      },
    ),
  );
}

enum PostSearchSheetTab {
  recent('Recent'),
  saved('Saved'),
  results('In results');

  const PostSearchSheetTab(this.label);

  final String label;
}

class PostSearchSheet extends StatefulWidget {
  const PostSearchSheet({
    super.key,
    required this.query,
    required this.onSubmit,
    this.posts = const [],
    this.filter,
    this.onShowHidden,
    this.onAllRecent,
    this.onOpenPool,
  });

  final String query;
  final ValueSetter<String> onSubmit;
  final List<Post> posts;
  final PostFilter? filter;
  final VoidCallback? onShowHidden;
  final VoidCallback? onAllRecent;
  final ValueChanged<Pool>? onOpenPool;

  @override
  State<PostSearchSheet> createState() => _PostSearchSheetState();
}

class _PostSearchSheetState extends State<PostSearchSheet> with FocusOnArrival {
  late final QueryFieldController controller = QueryFieldController(
    query: widget.query,
  );
  final FocusNode focus = FocusNode();
  final Map<String, TagPreview> previews = {};

  @override
  FocusNode get arrivalFocus => focus;
  PostSearchSheetTab tab = PostSearchSheetTab.recent;
  bool catalog = false;
  MetaKind? building;

  bool get panel => catalog || building != null;

  bool get shown => panel && !focus.hasFocus;

  @override
  void initState() {
    super.initState();
    focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (panel) setState(() {});
  }

  void _openPanel(MetaKind? kind) {
    focus.unfocus();
    setState(() {
      catalog = true;
      building = kind;
    });
  }

  void _closePanel() => setState(() {
    catalog = false;
    building = null;
  });

  void _tapChip(int index) {
    final MetaKind? kind = metaKindOf(controller.terms[index]);
    if (kind != null) {
      _openPanel(kind);
    } else {
      controller.select(index);
    }
  }

  void _tapMember(int index, int member) {
    final String name = groupMembers(controller.terms[index])[member];
    final MetaKind? kind = metaKindOf(name);
    if (kind != null) {
      _openPanel(kind);
    } else {
      controller.selectMember(index, member);
    }
  }

  @override
  void dispose() {
    focus.removeListener(_onFocus);
    controller.dispose();
    focus.dispose();
    super.dispose();
  }

  void submit([String? query]) {
    final String value = query ?? controller.query;
    Navigator.of(context).pop();
    widget.onSubmit(value);
  }

  void append(String tag) => controller.commit(tag);

  int? unknownIn(List<String> terms) {
    for (int i = terms.length - 1; i >= 0; i--) {
      if (!tagPreviewNames([terms[i]]).contains(tagPreviewKey(terms[i]))) {
        continue;
      }
      if (previews[tagPreviewKey(terms[i])]?.postCount == 0) return i;
    }
    return null;
  }

  Widget body(int? unknown) {
    if (controller.selected case final int index) {
      if (controller.selectedMember case final int member) {
        return QueryChipActions(
          term: groupMembers(controller.terms[index])[member],
          onChange: (term) =>
              controller.leave(index, member, excluded: term.startsWith('-')),
          onLeave: () => controller.leave(index, member),
          onRemove: () => controller.removeMember(index, member),
        );
      }
      return QueryChipActions(
        term: controller.terms[index],
        onChange: (term) => controller.replace(index, term),
        onRemove: () => controller.remove(index),
        onGroup: () => controller.group(index),
      );
    }
    if (controller.typed.isNotEmpty) {
      return Debounced(
        value: controller.typed,
        builder: (context, typed) => PostSearchSuggestions(
          typed: typed,
          onPick: append,
          onType: controller.retype,
          onBuild: (kind) {
            controller.retype('');
            _openPanel(kind);
          },
        ),
      );
    }
    if (unknown != null) {
      final String term = controller.terms[unknown];
      final String prefix = term.substring(
        0,
        term.length - tagWithoutPrefix(term).length,
      );
      return PostSearchSuggestions(
        typed: term,
        onPick: (value) => controller.replace(
          unknown,
          value.startsWith(prefix) ? value : '$prefix$value',
        ),
      );
    }
    return switch (tab) {
      PostSearchSheetTab.recent => RecentPostSearches(
        onPick: submit,
        onAll: widget.onAllRecent,
      ),
      PostSearchSheetTab.saved => SavedPostSearches(onPick: submit),
      PostSearchSheetTab.results => ResultTags(
        posts: widget.posts,
        onAdd: append,
        onExclude: (tag) => append('-$tag'),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool left = Handedness.of(context) == Handedness.left;
    final Color well = AppStyle.of(context).well;
    final String? me = context.watch<Client>().identity.username;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focus]),
      builder: (context, child) => QueryBuilder(
        query: context.watch<Client>().tags.usePreview(
          names: tagPreviewNames(controller.terms),
        ),
        builder: (context, state) {
          for (final TagPreview preview in state.data ?? const <TagPreview>[]) {
            previews[preview.name] = preview;
          }
          final int? unknown = unknownIn(controller.terms);
          final bool tabs =
              !shown &&
              controller.selected == null &&
              controller.typed.isEmpty &&
              unknown == null;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetGrip(),
              if (shown)
                Flexible(
                  child: SingleChildScrollView(
                    primary: false,
                    reverse: true,
                    child: AnimatedSize(
                      duration: defaultAnimationDuration,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.bottomCenter,
                      child: MetaPanel(
                        controller: controller,
                        me: me,
                        pools: PoolBuilder(
                          controller: controller,
                          onOpenPool: widget.onOpenPool,
                        ),
                        sets: me == null
                            ? null
                            : SetBuilder(controller: controller, me: me),
                        kind: building,
                        onPick: _openPanel,
                        onBack: building != null
                            ? () => _openPanel(null)
                            : _closePanel,
                      ),
                    ),
                  ),
                )
              else
                body(unknown),
              if (tabs)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      for (final PostSearchSheetTab value
                          in PostSearchSheetTab.values)
                        Expanded(
                          child: SearchSheetTab(
                            label: value.label,
                            selected: value == tab,
                            onTap: () => setState(() => tab = value),
                          ),
                        ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                decoration: shown
                    ? BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppStyle.of(context).line),
                        ),
                      )
                    : null,
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    textDirection: left ? TextDirection.rtl : TextDirection.ltr,
                    spacing: 6,
                    children: [
                      if (widget.filter case final filter?
                          when widget.onShowHidden != null)
                        ListenableBuilder(
                          listenable: filter,
                          builder: (context, child) {
                            if (filter.matchCountsByEntry.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return SheetButton(
                              color: well,
                              onTap: widget.onShowHidden!,
                              icon: Icons.block,
                              label:
                                  constraints.maxWidth >= searchSheetLabelWidth
                                  ? 'Blacklist'
                                  : null,
                              tooltip: 'Blacklist',
                              count: filter.blockedCount,
                            );
                          },
                        ),
                      SheetFiltersButton(
                        open: shown,
                        count: controller.terms
                            .where((e) => metaKindOf(e) != null)
                            .length,
                        onTap: shown ? _closePanel : () => _openPanel(building),
                      ),
                      const Spacer(),
                      SheetSearchButton(onTap: submit),
                    ],
                  ),
                ),
              ),
              Padding(
                key: const ValueKey('field'),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    QueryField(
                      controller: controller,
                      focusNode: focus,
                      onSubmit: submit,
                      onChipTap: _tapChip,
                      onMemberTap: _tapMember,
                      previews: previews,
                      color: well,
                    ),
                    if (unknown != null)
                      Text(
                        '${tagToTitle(tagWithoutPrefix(controller.terms[unknown]))} '
                        'has no posts. Did you mean one of these?',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
