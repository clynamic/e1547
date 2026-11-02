import 'package:e1547/client/client.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

final DateFormat poolDateWords = DateFormat('d MMM');

String poolCountWords(Pool pool) => switch (pool.category) {
  PoolCategory.series => '${pool.postCount} pages',
  PoolCategory.collection => '${pool.postCount} posts',
};

String poolKindWords(PoolCategory category) => switch (category) {
  PoolCategory.series => 'Series',
  PoolCategory.collection => 'Collection',
};

String poolSubtitle(Pool pool, {bool detailed = false}) => [
  poolKindWords(pool.category),
  poolCountWords(pool),
  if (detailed && pool.category == PoolCategory.series)
    if (pool.active)
      'updated ${poolDateWords.format(pool.updatedAt)}'
    else
      'finished',
].join(' · ');

String poolParamsWords(PoolParams params) {
  final PoolOrder order = params.order ?? PoolOrder.updatedAt;
  final List<String> filters = [
    if (params.category case final category?) poolKindWords(category),
    if (params.active == true) 'active',
    if (params.active == false) 'inactive',
    if (params.creator case final creator?) 'by $creator',
    if (params.description case final description?) 'about $description',
  ];
  if (filters.isNotEmpty) {
    return [...filters, if (params.order != null) order.words].join(' · ');
  }
  if (params.name?.isEmpty ?? true) return order.label;
  return ['Series and collections', order.words].join(' · ');
}

int poolFilterCount(PoolParams params) => [
  params.category,
  params.active,
  params.creator,
  params.description,
  params.order,
].nonNulls.length;

void openPool(BuildContext context, Pool pool) => Navigator.of(
  context,
).push(MaterialPageRoute(builder: (context) => PoolPage(pool: pool)));

class PoolCard extends StatelessWidget {
  const PoolCard({super.key, required this.pool, required this.onTap});

  final Pool pool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CoverCard(
    cover: CardCover(id: pool.postIds.firstOrNull),
    title: tagToName(pool.name),
    subtitle: Text(poolSubtitle(pool)),
    onTap: onTap,
    onLongPress: () => showPoolPrompt(context: context, pool: pool),
  );
}

class SliverPoolGrid extends StatelessWidget {
  const SliverPoolGrid({super.key, required this.state, required this.query});

  final InfiniteQueryStatus<List<Pool>, int> state;
  final InfiniteQuery<List<int>, int> query;

  @override
  Widget build(BuildContext context) => SliverCoverCardGrid<Pool>(
    state: state,
    query: query,
    itemBuilder: (context, pool) =>
        PoolCard(pool: pool, onTap: () => openPool(context, pool)),
    skeleton: CoverCardSkeleton(coverRatio: cardCoverRatio(context)),
    empty: 'No pools',
    error: 'Failed to load pools',
  );
}

class PoolDock extends StatelessWidget {
  const PoolDock({super.key, required this.params, required this.sheet});

  final PoolParamsController params;
  final AppSheet<void> Function() sheet;

  @override
  Widget build(BuildContext context) => NameSearchDock(
    params: params,
    name: () => params.value.name,
    hint: () => 'Pool name',
    words: () => poolParamsWords(params.value),
    count: () => poolFilterCount(params.value),
    sheet: sheet,
  );
}

AppSheet<void> poolSearchSheet(BuildContext context) {
  final PoolParamsController params = context.read<PoolParamsController>();
  final NavigatorState page = Navigator.of(context);
  return floatingSearchSheet(
    builder: (sheetContext) => PoolSearchSheet(
      params: params.value,
      onSubmit: (value) => params.value = value,
      onOpen: (pool) {
        Navigator.of(sheetContext).pop();
        openPool(page.context, pool);
      },
    ),
  );
}

class PoolSearchSheet extends StatelessWidget {
  const PoolSearchSheet({
    super.key,
    required this.params,
    required this.onSubmit,
    required this.onOpen,
  });

  final PoolParams params;
  final ValueChanged<PoolParams> onSubmit;
  final ValueChanged<Pool> onOpen;

  @override
  Widget build(BuildContext context) => NameSearchSheet<PoolParams>(
    params: params,
    name: params.name,
    hint: (_) => 'Pool name',
    suggestions: (params, typed) => PoolSuggestions(
      params: params.copyWith(name: typed),
      onPick: onOpen,
    ),
    filters: (params, onChange) =>
        PoolFilterPanel(params: params, onChange: onChange),
    count: poolFilterCount,
    clear: (_) => const PoolParams(),
    onSubmit: (params, name) => onSubmit(params.copyWith(name: name)),
  );
}

class PoolSuggestions extends StatelessWidget {
  const PoolSuggestions({
    super.key,
    required this.params,
    required this.onPick,
  });

  final PoolParams params;
  final ValueChanged<Pool> onPick;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.pools.useSearch(query: params.toQuery()),
      builder: (context, state) => LastValue<List<Pool>>(
        value: state.data,
        builder: (context, data) {
          final List<Pool> pools = (data ?? const <Pool>[])
              .take(searchSheetEntries)
              .toList();
          if (pools.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final Pool pool in pools)
                  CoverRow(
                    cover: pool.postIds.firstOrNull,
                    title: tagToName(pool.name),
                    subtitle: Text(poolSubtitle(pool, detailed: true)),
                    onTap: () => onPick(pool),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class PoolFilterPanel extends StatelessWidget {
  const PoolFilterPanel({
    super.key,
    required this.params,
    required this.onChange,
  });

  final PoolParams params;
  final ValueChanged<PoolParams> onChange;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      FormSection(
        label: 'Category',
        child: FormSegments<PoolCategory?>(
          values: const [null, PoolCategory.series, PoolCategory.collection],
          label: (value) => value == null ? 'Any' : poolKindWords(value),
          selected: params.category,
          onPick: (value) => onChange(params.copyWith(category: value)),
        ),
      ),
      FormSection(
        label: 'Status',
        child: FormSegments<bool?>(
          values: const [null, true, false],
          label: (value) => switch (value) {
            null => 'Any',
            true => 'Active',
            false => 'Inactive',
          },
          selected: params.active,
          onPick: (value) => onChange(params.copyWith(active: value)),
        ),
      ),
      FormSection(
        label: 'By',
        child: UserNameField(
          value: params.creator,
          hint: 'Anyone',
          onChanged: (value) => onChange(params.copyWith(creator: value)),
        ),
      ),
      FormSection(
        label: 'Description',
        child: FormTextField(
          value: params.description,
          hint: 'Words in the description',
          onChanged: (value) => onChange(params.copyWith(description: value)),
        ),
      ),
      FormSection(
        label: 'Order',
        child: FormChips<PoolOrder>(
          values: PoolOrder.values,
          label: (value) => switch (value) {
            PoolOrder.updatedAt => 'Last updated',
            _ => value.label,
          },
          selected: params.order ?? PoolOrder.updatedAt,
          onPick: (value) => onChange(
            params.copyWith(order: value == PoolOrder.updatedAt ? null : value),
          ),
        ),
      ),
    ],
  );
}
