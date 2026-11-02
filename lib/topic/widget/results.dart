import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

String topicParamsWords(TopicParams params) => params.title?.isEmpty ?? true
    ? 'Recently active'
    : 'Topics · most recent reply';

int topicReplies(Topic topic) => topic.responseCount - 1;

String topicMeta(Topic topic, {DateTime? now}) {
  if (topicReplies(topic) > 0) {
    return '${topic.updater} replied · '
        '${DateFormatting.age(topic.updatedAt, now: now)}';
  }
  return '${topic.creator} · ${DateFormatting.age(topic.createdAt, now: now)}';
}

void openTopic(BuildContext context, Topic topic) => Navigator.of(
  context,
).push(MaterialPageRoute(builder: (context) => TopicRepliesPage(topic: topic)));

class SearchForum extends StatelessWidget {
  const SearchForum({super.key, required this.top, required this.dimmed});

  final SliverTop top;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final TopicParamsController params = context.watch<TopicParamsController>();
    return TopicPageQueryBuilder(
      builder: (context, state, query) => NavBarDock(
        builder: dimmed
            ? null
            : (_) => TopicDock(
                params: params,
                sheet: () => topicSearchSheet(context),
              ),
        child: LimitedWidthLayout(
          child: RefreshShortcuts(
            onRefresh: query.invalidate,
            child: CustomScrollView(
              primary: true,
              physics: refreshPhysics,
              slivers: [
                ...top(query.invalidate),
                SliverDim(
                  dimmed: dimmed,
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: TopicCategoryChips(
                          selected: params.value.category,
                          onSelect: (category) => params.update(
                            (value) => value.copyWith(category: category),
                          ),
                        ),
                      ),
                      SliverBottomInsetPadding(
                        padding: EdgeInsets.only(
                          bottom: defaultListPadding.bottom,
                        ),
                        sliver: SliverSkeletonPaging<Topic>(
                          state: state.paging,
                          fetchNextPage: query.getNextPage,
                          ghost: TopicGhost.new,
                          builder: (context, paging, fetchNextPage) =>
                              PagedSliverList<int, Topic>(
                                state: paging,
                                fetchNextPage: fetchNextPage,
                                builderDelegate:
                                    defaultPagedChildBuilderDelegate(
                                      onRetry: query.getNextPage,
                                      itemBuilder: (context, topic, index) =>
                                          TopicRow(
                                            topic: topic,
                                            onTap: () =>
                                                openTopic(context, topic),
                                          ),
                                      onEmpty: const Text('No topics'),
                                      onError: const Text(
                                        'Failed to load topics',
                                      ),
                                    ),
                              ),
                        ),
                      ),
                    ],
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

class TopicCategoryChips extends StatelessWidget {
  const TopicCategoryChips({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final TopicCategory? selected;
  final ValueChanged<TopicCategory?> onSelect;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
    child: Row(
      spacing: 8,
      children: [
        TopicCategoryChip(
          label: 'All',
          selected: selected == null,
          onTap: () => onSelect(null),
        ),
        for (final TopicCategory category in TopicCategory.values)
          TopicCategoryChip(
            label: category.label,
            selected: selected == category,
            onTap: () => onSelect(category),
          ),
      ],
    ),
  );
}

class TopicCategoryChip extends StatelessWidget {
  const TopicCategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.16)
          : AppStyle.of(context).well,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        side: BorderSide(color: selected ? accent : Colors.transparent),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: selected ? accent : null),
          ),
        ),
      ),
    );
  }
}

class TopicRow extends StatelessWidget {
  const TopicRow({super.key, required this.topic, required this.onTap});

  final Topic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color dim = dimTextColor(context);
    final Color faint = dimTextColor(context, lowTextOpacity);
    final Color strong = topic.locked ? dim : theme.colorScheme.onSurface;
    final TopicCategory? category = TopicCategory.byId(topic.categoryId);
    return InkWell(
      onTap: onTap,
      onLongPress: () => showTopicPrompt(context: context, topic: topic),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppStyle.of(context).line)),
        ),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  if (category != null)
                    Text(
                      category.label,
                      style: TextStyle(fontSize: 12, color: dim),
                    ),
                  Text.rich(
                    TextSpan(
                      children: [
                        if (topic.locked)
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(Icons.lock, size: 16, color: faint),
                            ),
                          ),
                        TextSpan(text: topic.title),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 16,
                      height: 22 / 16,
                      color: strong,
                    ),
                  ),
                  Text(
                    topicMeta(topic),
                    style: TextStyle(fontSize: 13, color: faint),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 4,
              children: [
                Text(
                  '${topicReplies(topic)}',
                  style: TextStyle(fontSize: 15, color: strong),
                ),
                Text(
                  DateFormatting.age(topic.updatedAt),
                  style: TextStyle(fontSize: 12, color: faint),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TopicDock extends StatelessWidget {
  const TopicDock({super.key, required this.params, required this.sheet});

  final TopicParamsController params;
  final AppSheet<void> Function() sheet;

  @override
  Widget build(BuildContext context) => NameSearchDock(
    params: params,
    name: () => params.value.title,
    hint: 'Topic title',
    words: () => topicParamsWords(params.value),
    sheet: sheet,
  );
}

AppSheet<void> topicSearchSheet(BuildContext context) {
  final TopicParamsController params = context.read<TopicParamsController>();
  final NavigatorState page = Navigator.of(context);
  return floatingSearchSheet(
    builder: (sheetContext) => TopicSearchSheet(
      params: params.value,
      onSubmit: (value) => params.value = value,
      onOpen: (topic) {
        Navigator.of(sheetContext).pop();
        openTopic(page.context, topic);
      },
    ),
  );
}

class TopicSearchSheet extends StatelessWidget {
  const TopicSearchSheet({
    super.key,
    required this.params,
    required this.onSubmit,
    required this.onOpen,
  });

  final TopicParams params;
  final ValueChanged<TopicParams> onSubmit;
  final ValueChanged<Topic> onOpen;

  @override
  Widget build(BuildContext context) => NameSearchSheet<TopicParams>(
    params: params,
    name: params.title,
    hint: 'Topic title',
    suggestions: (params, typed) => TopicSuggestions(
      params: params.copyWith(title: typed),
      onPick: onOpen,
    ),
    onSubmit: (params, title) => onSubmit(params.copyWith(title: title)),
  );
}

class TopicSuggestions extends StatelessWidget {
  const TopicSuggestions({
    super.key,
    required this.params,
    required this.onPick,
  });

  final TopicParams params;
  final ValueChanged<Topic> onPick;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.topics.useSearch(query: params.toQuery()),
      builder: (context, state) {
        final List<Topic> topics = (state.data ?? const <Topic>[])
            .take(searchSheetEntries)
            .toList();
        if (topics.isEmpty) return const SizedBox.shrink();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final Topic topic in topics)
              TopicRow(topic: topic, onTap: () => onPick(topic)),
          ],
        );
      },
    );
  }
}
