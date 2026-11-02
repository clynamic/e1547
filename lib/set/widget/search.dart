import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/set/set.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

final NumberFormat postSetCountFormat = NumberFormat.decimalPattern('en');

String postSetName(PostSet set) => set.name.replaceAll('_', ' ');

String postSetCountWords(PostSet set) =>
    '${postSetCountFormat.format(set.postCount)} posts';

String postSetSubtitle(PostSet set) =>
    '${postSetCountWords(set)} · ${set.public ? 'public' : 'private'}';

String postSetParamsWords(PostSetParams params) {
  final List<String> filters = [
    if (params.shortname case final shortname?) 'short name $shortname',
    if (params.creator case final creator?) 'by $creator',
  ];
  return [
    ...filters,
    if (filters.isEmpty || params.order != null)
      (params.order ?? PostSetOrder.updatedAt).label,
  ].join(' · ');
}

int postSetFilterCount(PostSetParams params) =>
    [params.shortname, params.creator, params.order].nonNulls.length;

void openPostSet(BuildContext context, PostSet set) =>
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            PostsPage(params: PostParams(tags: 'set:${set.shortname}')),
      ),
    );

class VisiblePostSetFilter extends FilterController<PostSet> {
  VisiblePostSetFilter({this.userId});

  final int? userId;

  @override
  Object idOf(PostSet item) => item.id;

  @override
  bool filter(PostSet item) => item.public || item.creatorId == userId;
}

class MaintainedPostSetFilter extends FilterController<PostSet> {
  MaintainedPostSetFilter({required this.userId, this.name});

  final int userId;
  final String? name;

  @override
  Object idOf(PostSet item) => item.id;

  @override
  bool filter(PostSet item) =>
      item.creatorId != userId &&
      postSetName(item).toLowerCase().contains(
        (name ?? '').replaceAll('_', ' ').trim().toLowerCase(),
      );
}

class PostSetRow extends StatelessWidget {
  const PostSetRow({
    super.key,
    required this.set,
    required this.onTap,
    this.owned = true,
    this.tag,
  });

  final PostSet set;
  final VoidCallback onTap;
  final bool owned;
  final String? tag;

  @override
  Widget build(BuildContext context) => CoverRow(
    cover: set.postIds.firstOrNull,
    title: postSetName(set),
    subtitle: switch ((owned, tag)) {
      (true, null) => Text(postSetSubtitle(set)),
      (true, final String tag) => Text('${postSetCountWords(set)} · $tag'),
      (false, _) => PostSetByline(set: set, suffix: tag),
    },
    onTap: onTap,
  );
}

class PostSetCard extends StatelessWidget {
  const PostSetCard({super.key, required this.set, required this.onTap});

  final PostSet set;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CoverCard(
    cover: CardCover(id: set.postIds.firstOrNull),
    title: postSetName(set),
    subtitle: PostSetByline(set: set),
    onTap: onTap,
  );
}

class PostSetByline extends StatelessWidget {
  const PostSetByline({super.key, required this.set, this.suffix});

  final PostSet set;
  final String? suffix;

  @override
  Widget build(BuildContext context) => isSkeleton(context)
      ? Text(
          ['by ${set.shortname}', postSetCountWords(set), ?suffix].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        )
      : QueryBuilder(
          query: context.watch<Client>().users.usePartial(id: set.creatorId),
          builder: (context, state) {
            final PartialUser? user = state.data;
            return Text(
              [
                if (user != null) 'by ${user.name}',
                postSetCountWords(set),
                ?suffix,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            );
          },
        );
}

class SliverPostSetGrid extends StatelessWidget {
  const SliverPostSetGrid({
    super.key,
    required this.state,
    required this.query,
  });

  final InfiniteQueryStatus<List<PostSet>, int> state;
  final InfiniteQuery<List<int>, int> query;

  @override
  Widget build(BuildContext context) => SliverCoverCardGrid<PostSet>(
    state: state,
    query: query,
    itemBuilder: (context, set) =>
        PostSetCard(set: set, onTap: () => openPostSet(context, set)),
    ghost: PostSetGhost.new,
    empty: 'No sets',
    error: 'Failed to load sets',
  );
}

class PostSetDock extends StatelessWidget {
  const PostSetDock({super.key, required this.params, required this.sheet});

  final PostSetParamsController params;
  final AppSheet<void> Function() sheet;

  @override
  Widget build(BuildContext context) => NameSearchDock(
    params: params,
    name: () => params.value.name,
    hint: () => 'Set name',
    words: () => postSetParamsWords(params.value),
    count: () => postSetFilterCount(params.value),
    sheet: sheet,
  );
}

AppSheet<void> postSetSearchSheet(BuildContext context) {
  final PostSetParamsController params = context
      .read<PostSetParamsController>();
  final NavigatorState page = Navigator.of(context);
  return floatingSearchSheet(
    builder: (sheetContext) => PostSetSearchSheet(
      params: params.value,
      onSubmit: (value) => params.value = value,
      onOpen: (set) {
        Navigator.of(sheetContext).pop();
        openPostSet(page.context, set);
      },
    ),
  );
}

class PostSetSearchSheet extends StatelessWidget {
  const PostSetSearchSheet({
    super.key,
    required this.params,
    required this.onSubmit,
    required this.onOpen,
  });

  final PostSetParams params;
  final ValueChanged<PostSetParams> onSubmit;
  final ValueChanged<PostSet> onOpen;

  @override
  Widget build(BuildContext context) => NameSearchSheet<PostSetParams>(
    params: params,
    name: params.name,
    hint: (_) => 'Set name',
    suggestions: (params, typed) => PostSetSuggestions(
      params: params.copyWith(name: typed),
      onPick: onOpen,
    ),
    filters: (params, onChange) =>
        PostSetFilterPanel(params: params, onChange: onChange),
    count: postSetFilterCount,
    clear: (_) => const PostSetParams(),
    onSubmit: (params, name) => onSubmit(params.copyWith(name: name)),
  );
}

class PostSetSuggestions extends StatelessWidget {
  const PostSetSuggestions({
    super.key,
    required this.params,
    required this.onPick,
    this.tagged = false,
  });

  final PostSetParams params;
  final ValueChanged<PostSet> onPick;
  final bool tagged;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String? me = client.identity.username;
    Widget list(List<PostSet> sets) {
      final List<PostSet> shown = sets.take(searchSheetEntries).toList();
      if (shown.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final PostSet set in shown)
              PostSetRow(
                set: set,
                owned: set.creatorId == client.traits.value.userId,
                tag: tagged ? 'set:${set.shortname}' : null,
                onTap: () => onPick(set),
              ),
          ],
        ),
      );
    }

    final Query<List<PostSet>> everyone = client.sets.useSearch(
      query: params.toQuery(),
      limit: searchSheetEntries,
    );
    if (me == null) {
      return QueryBuilder(
        query: everyone,
        builder: (context, state) => LastValue<List<PostSet>>(
          value: state.data,
          builder: (context, sets) => list(sets ?? const []),
        ),
      );
    }
    return QueryBuilder(
      query: client.sets.useSearch(
        query: params.copyWith(creator: me).toQuery(),
        limit: searchSheetEntries,
      ),
      builder: (context, own) => QueryBuilder(
        query: everyone,
        builder: (context, all) {
          final List<PostSet>? mine = own.data;
          final List<PostSet>? everyone = all.data;
          final Set<int> seen = {...?mine?.map((e) => e.id)};
          return LastValue<List<PostSet>>(
            value: mine == null || everyone == null
                ? null
                : [
                    ...mine,
                    ...everyone.where((e) => e.public && !seen.contains(e.id)),
                  ],
            builder: (context, sets) => list(sets ?? const []),
          );
        },
      ),
    );
  }
}

class PostSetFilterPanel extends StatelessWidget {
  const PostSetFilterPanel({
    super.key,
    required this.params,
    required this.onChange,
  });

  final PostSetParams params;
  final ValueChanged<PostSetParams> onChange;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      FormSection(
        label: 'Short name',
        child: FormTextField(
          value: params.shortname,
          hint: 'Like riolu_faves',
          onChanged: (value) => onChange(params.copyWith(shortname: value)),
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
        label: 'Order',
        child: FormChips<PostSetOrder>(
          values: PostSetOrder.values,
          label: (value) => switch (value) {
            PostSetOrder.updatedAt => 'Last updated',
            _ => value.label,
          },
          selected: params.order ?? PostSetOrder.updatedAt,
          onPick: (value) => onChange(
            params.copyWith(
              order: value == PostSetOrder.updatedAt ? null : value,
            ),
          ),
        ),
      ),
    ],
  );
}
