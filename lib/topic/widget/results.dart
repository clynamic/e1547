import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';

String forumSearchWords(ForumSearch search) => switch (search.searchIn) {
  ForumSearchIn.titles when search.text?.isEmpty ?? true => [
    ?search.category?.label,
    if (search.pinnedFirst) 'Pinned first' else 'Recently active',
  ].join(' · '),
  ForumSearchIn.titles => [
    'Topics',
    ?search.category?.label,
    if (search.pinnedFirst) 'pinned first' else 'most recent reply',
  ].join(' · '),
  ForumSearchIn.posts => [
    'Posts',
    if (search.author case final author?) 'by $author',
    if (search.topicTitle case final title?) 'in $title',
    ?search.category?.label,
  ].join(' · '),
};

String forumSearchHint(ForumSearch search) => switch (search.searchIn) {
  ForumSearchIn.titles => 'Topic title',
  ForumSearchIn.posts => 'Words in posts',
};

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
    final ForumSearchController search = context.watch<ForumSearchController>();
    final ForumSearch value = search.value;
    Widget page(Future<void> Function() refresh, Widget list) => NavBarDock(
      builder: dimmed
          ? null
          : (_) => TopicDock(
              search: search,
              sheet: () => topicSearchSheet(context),
            ),
      child: LimitedWidthLayout(
        child: RefreshShortcuts(
          onRefresh: refresh,
          child: CustomScrollView(
            primary: true,
            physics: refreshPhysics,
            slivers: [
              ...top(refresh),
              SliverDim(
                dimmed: dimmed,
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: TopicCategoryChips(
                        selected: value.category,
                        onSelect: (category) => search.update(
                          (value) => value.copyWith(category: category),
                        ),
                      ),
                    ),
                    SliverBottomInsetPadding(
                      padding: EdgeInsets.only(
                        bottom: defaultListPadding.bottom,
                      ),
                      sliver: list,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return switch (value.searchIn) {
      ForumSearchIn.titles => TopicPageQueryBuilder(
        query: value.topicQuery(),
        builder: (context, state, query) => page(
          query.invalidate,
          SliverSkeletonPaging<Topic>(
            state: state.paging,
            fetchNextPage: query.getNextPage,
            ghost: TopicGhost.new,
            builder: (context, paging, fetchNextPage) =>
                PagedSliverList<int, Topic>(
                  state: paging,
                  fetchNextPage: fetchNextPage,
                  builderDelegate: defaultPagedChildBuilderDelegate(
                    onRetry: query.getNextPage,
                    itemBuilder: (context, topic, index) => TopicRow(
                      topic: topic,
                      onTap: () => openTopic(context, topic),
                    ),
                    onEmpty: const Text('No topics'),
                    onError: const Text('Failed to load topics'),
                  ),
                ),
          ),
        ),
      ),
      ForumSearchIn.posts => FilterControllerProvider(
        create: (_) => ReplyFilter(context.read<Client>()),
        keys: (_) => [context.read<Client>()],
        child: ReplyPageQueryBuilder(
          query: value.postQuery(),
          builder: (context, state, query) => page(
            query.invalidate,
            SliverSkeletonPaging<Reply>(
              state: state.paging,
              fetchNextPage: query.getNextPage,
              ghost: ReplyGhost.new,
              builder: (context, paging, fetchNextPage) =>
                  PagedSliverList<int, Reply>(
                    state: paging,
                    fetchNextPage: fetchNextPage,
                    builderDelegate: defaultPagedChildBuilderDelegate(
                      onRetry: query.getNextPage,
                      itemBuilder: (context, reply, index) =>
                          ForumPostRow(reply: reply),
                      onEmpty: const Text('No posts'),
                      onError: const Text('Failed to load posts'),
                    ),
                  ),
            ),
          ),
        ),
      ),
    };
  }
}

class ForumPostRow extends StatelessWidget {
  const ForumPostRow({super.key, required this.reply});

  final Reply reply;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final Color dim = dimTextColor(context);
    if (isSkeleton(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'In ${const TopicGhost().title}',
              style: TextStyle(fontSize: 12, color: dim),
            ),
          ),
          ReplyRow(reply: reply),
        ],
      );
    }
    return QueryBuilder(
      query: client.topics.useGet(id: reply.topicId),
      builder: (context, state) {
        final Topic? topic = state.data;
        return InkWell(
          onTap: topic == null ? null : () => openTopic(context, topic),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  switch (topic) {
                    final Topic topic => 'In ${topic.title}',
                    null when state.isError => 'In topic #${reply.topicId}',
                    null => loadingWords,
                  },
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: dim),
                ),
              ),
              ReplyRow(reply: reply),
            ],
          ),
        );
      },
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
  const TopicDock({super.key, required this.search, required this.sheet});

  final ForumSearchController search;
  final AppSheet<void> Function() sheet;

  @override
  Widget build(BuildContext context) => NameSearchDock(
    params: search,
    name: () => search.value.text,
    hint: () => forumSearchHint(search.value),
    words: () => forumSearchWords(search.value),
    count: () => search.value.filterCount,
    sheet: sheet,
  );
}

AppSheet<void> topicSearchSheet(BuildContext context) {
  final ForumSearchController search = context.read<ForumSearchController>();
  final NavigatorState page = Navigator.of(context);
  return floatingSearchSheet(
    builder: (sheetContext) => TopicSearchSheet(
      search: search.value,
      onSubmit: (value) => search.value = value,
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
    required this.search,
    required this.onSubmit,
    required this.onOpen,
  });

  final ForumSearch search;
  final ValueChanged<ForumSearch> onSubmit;
  final ValueChanged<Topic> onOpen;

  @override
  Widget build(BuildContext context) => NameSearchSheet<ForumSearch>(
    params: search,
    name: search.text,
    hint: forumSearchHint,
    suggestions: (search, typed) => switch (search.searchIn) {
      ForumSearchIn.titles => TopicSuggestions(
        params: TopicParams(title: typed, category: search.category),
        onPick: onOpen,
      ),
      ForumSearchIn.posts => const SizedBox.shrink(),
    },
    filters: (search, onChange) =>
        ForumFilterPanel(search: search, onChange: onChange),
    count: (search) => search.filterCount,
    clear: (search) => search.cleared(),
    onSubmit: (search, text) => onSubmit(search.copyWith(text: text)),
  );
}

class ForumFilterPanel extends StatelessWidget {
  const ForumFilterPanel({
    super.key,
    required this.search,
    required this.onChange,
  });

  final ForumSearch search;
  final ValueChanged<ForumSearch> onChange;

  @override
  Widget build(BuildContext context) {
    final Widget category = FormSection(
      label: 'Category',
      child: FormChips<TopicCategory?>(
        values: const [null, ...TopicCategory.values],
        label: (value) => value?.label ?? 'Any',
        selected: search.category,
        onPick: (value) => onChange(search.copyWith(category: value)),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        FormSection(
          label: 'Search in',
          child: FormSegments<ForumSearchIn>(
            values: ForumSearchIn.values,
            label: (value) => value.label,
            selected: search.searchIn,
            onPick: (value) => onChange(search.copyWith(searchIn: value)),
          ),
        ),
        ...switch (search.searchIn) {
          ForumSearchIn.titles => [
            category,
            FormSection(
              label: 'Order',
              child: FormSegments<bool>(
                values: const [false, true],
                label: (value) => value ? 'Pinned first' : 'Recent activity',
                selected: search.pinnedFirst,
                onPick: (value) =>
                    onChange(search.copyWith(pinnedFirst: value)),
              ),
            ),
          ],
          ForumSearchIn.posts => [
            FormSection(
              label: 'By',
              child: UserNameField(
                value: search.author,
                hint: 'Anyone',
                onChanged: (value) => onChange(search.copyWith(author: value)),
              ),
            ),
            FormSection(
              label: 'In topics titled',
              child: FormTextField(
                value: search.topicTitle,
                hint: 'Any topic',
                onChanged: (value) =>
                    onChange(search.copyWith(topicTitle: value)),
              ),
            ),
            category,
          ],
        },
      ],
    );
  }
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
      builder: (context, state) => LastValue<List<Topic>>(
        value: state.data,
        builder: (context, data) {
          final List<Topic> topics = (data ?? const <Topic>[])
              .take(searchSheetEntries)
              .toList();
          if (topics.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final Topic topic in topics)
                  TopicSuggestionRow(topic: topic, onTap: () => onPick(topic)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class TopicSuggestionRow extends StatelessWidget {
  const TopicSuggestionRow({
    super.key,
    required this.topic,
    required this.onTap,
  });

  final Topic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppStyle.of(context).line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            topic.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14),
          ),
          Text(
            topicSubtitle(topic),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: dimTextColor(context)),
          ),
        ],
      ),
    ),
  );
}
