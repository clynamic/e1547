import 'package:e1547/client/client.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/set/set.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

String? setNameOf(String term) {
  final meta = splitMeta(term);
  if (meta == null || meta.name != 'set') return null;
  return meta.value;
}

class PoolSetBuilder extends StatefulWidget {
  const PoolSetBuilder({
    super.key,
    required this.controller,
    this.me,
    this.onOpenPool,
  });

  final QueryFieldController controller;
  final String? me;
  final ValueChanged<Pool>? onOpenPool;

  @override
  State<PoolSetBuilder> createState() => _PoolSetBuilderState();
}

class _PoolSetBuilderState extends State<PoolSetBuilder> {
  late bool sets =
      widget.me != null &&
      widget.controller.terms.any((e) => setNameOf(e) != null);

  void _write(String key, String? term) =>
      widget.controller.replaceWhere((e) => splitMeta(e)?.name == key, [?term]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, child) {
      final List<String> terms = widget.controller.terms;
      final int? pool = terms.map(poolIdOf).nonNulls.firstOrNull;
      final String? set = terms.map(setNameOf).nonNulls.firstOrNull;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (widget.me != null)
            Segments<bool>(
              values: const [false, true],
              label: (value) => value ? 'Sets' : 'Pools',
              selected: sets,
              onPick: (value) => setState(() => sets = value),
            ),
          if (sets)
            OwnSetChoices(
              me: widget.me!,
              picked: set,
              onPick: (value) =>
                  _write('set', value == set ? null : 'set:$value'),
            )
          else if (pool != null)
            PickedPool(
              id: pool,
              onRemove: () => _write('pool', null),
              onOpen: widget.onOpenPool,
            )
          else
            RecentPoolChoices(onPick: (value) => _write('pool', 'pool:$value')),
        ],
      );
    },
  );
}

class RecentPoolChoices extends StatelessWidget {
  const RecentPoolChoices({super.key, required this.onPick});

  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.pools.useSearch(
        query: const PoolParams().toQuery(),
        limit: 4,
      ),
      builder: (context, state) {
        final List<Pool>? loaded = state.data;
        final List<Pool> pools = loaded ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const MetaLabel('Recently updated'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                for (int i = 0; i < 4; i++)
                  Expanded(
                    child: i < pools.length
                        ? PoolChoice(
                            pool: pools[i],
                            onTap: () => onPick(pools[i].id),
                          )
                        : loaded == null
                        ? const PoolChoiceSkeleton()
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class PoolChoice extends StatelessWidget {
  const PoolChoice({super.key, required this.pool, required this.onTap});

  final Pool pool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          SizedBox(
            height: 92,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).smallRadius,
              ),
              child: PostCover(id: pool.postIds.firstOrNull),
            ),
          ),
          Text(
            tagToName(pool.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
          Text(
            poolCountWords(pool),
            style: TextStyle(fontSize: 11, color: dimTextColor(context)),
          ),
        ],
      ),
    );
  }
}

class PoolChoiceSkeleton extends StatelessWidget {
  const PoolChoiceSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Container(
        height: 92,
        decoration: BoxDecoration(
          color: AppStyle.of(context).skeleton,
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        ),
      ),
      const SkeletonLine(fontSize: 13, widthFactor: 0.8),
      const SkeletonLine(fontSize: 11, widthFactor: 0.5),
    ],
  );
}

class PickedPool extends StatelessWidget {
  const PickedPool({
    super.key,
    required this.id,
    required this.onRemove,
    this.onOpen,
  });

  final int id;
  final VoidCallback onRemove;
  final ValueChanged<Pool>? onOpen;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return QueryBuilder(
      query: context.watch<Client>().pools.useGet(id: id),
      builder: (context, state) {
        final Pool? pool = state.data;
        if (pool == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              const CoverRowSkeleton(),
              if (onOpen != null)
                Material(
                  color: AppStyle.of(context).well,
                  borderRadius: BorderRadius.circular(
                    AppStyle.of(context).smallRadius,
                  ),
                  child: const SizedBox(height: 44),
                ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            CoverRow(
              cover: pool.postIds.firstOrNull,
              title: tagToName(pool.name),
              subtitle: Text(poolSubtitle(pool)),
              trailing: Icon(Icons.check, color: theme.colorScheme.primary),
              onTap: onRemove,
            ),
            if (onOpen case final open?)
              Material(
                color: AppStyle.of(context).well,
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                clipBehavior: Clip.antiAlias,
                child: SheetLink(
                  label: 'Open the pool as pages',
                  padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
                  onTap: () => open(pool),
                ),
              ),
          ],
        );
      },
    );
  }
}

class OwnSetChoices extends StatelessWidget {
  const OwnSetChoices({
    super.key,
    required this.me,
    required this.picked,
    required this.onPick,
  });

  final String me;
  final String? picked;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.sets.useSearch(query: PostSetParams(creator: me).toQuery()),
      builder: (context, state) {
        final List<PostSet>? loaded = state.data;
        if (loaded == null) {
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CoverRowSkeleton(),
              CoverRowSkeleton(),
              CoverRowSkeleton(),
            ],
          );
        }
        final List<PostSet> sets = loaded;
        if (sets.isEmpty) return const MetaLabel('You have no sets');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final PostSet set in sets)
              CoverRow(
                cover: set.postIds.firstOrNull,
                title: tagToName(set.name),
                subtitle: Text(
                  [
                    postSetCountWords(set),
                    if (set.public) 'public',
                  ].join(' · '),
                ),
                trailing: set.shortname == picked
                    ? Icon(Icons.check, color: theme.colorScheme.primary)
                    : null,
                onTap: () => onPick(set.shortname),
              ),
          ],
        );
      },
    );
  }
}
