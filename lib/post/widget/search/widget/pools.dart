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

class PoolBuilder extends StatelessWidget {
  const PoolBuilder({super.key, required this.controller, this.onOpenPool});

  final QueryFieldController controller;
  final ValueChanged<Pool>? onOpenPool;

  void _write(String? term) =>
      controller.replaceWhere((e) => splitMeta(e)?.name == 'pool', [?term]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, child) {
      final int? pool = controller.terms.map(poolIdOf).nonNulls.firstOrNull;
      if (pool != null) {
        return PickedPool(
          id: pool,
          onRemove: () => _write(null),
          onOpen: onOpenPool,
        );
      }
      return RecentPoolChoices(onPick: (value) => _write('pool:$value'));
    },
  );
}

class SetBuilder extends StatelessWidget {
  const SetBuilder({super.key, required this.controller, required this.me});

  final QueryFieldController controller;
  final String me;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, child) {
      final String? set = controller.terms.map(setNameOf).nonNulls.firstOrNull;
      return OwnSetChoices(
        me: me,
        picked: set,
        onPick: (value) => controller.replaceWhere(
          (e) => splitMeta(e)?.name == 'set',
          [if (value != set) 'set:$value'],
        ),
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
        final List<Pool> pools =
            loaded ?? [for (int i = 0; i < 4; i++) PoolGhost(i)];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const MetaLabel('Recently updated'),
            Skeletonizer(
              enabled: loaded == null,
              child: Row(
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
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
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
            child: Skeleton.leaf(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                child: PostCover(id: pool.postIds.firstOrNull),
              ),
            ),
          ),
          Text(
            poolName(pool),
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
        final Pool? loaded = state.data;
        final Pool pool = loaded ?? const PoolGhost();
        return Skeletonizer(
          enabled: loaded == null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              CoverRow(
                cover: pool.postIds.firstOrNull,
                title: poolName(pool),
                subtitle: Text(poolSubtitle(pool)),
                trailing: Skeleton.keep(
                  child: Icon(Icons.check, color: theme.colorScheme.primary),
                ),
                onTap: onRemove,
              ),
              if (onOpen case final open?)
                Skeleton.keep(
                  child: Material(
                    color: AppStyle.of(context).well,
                    borderRadius: BorderRadius.circular(
                      AppStyle.of(context).smallRadius,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SheetLink(
                      label: 'Open the pool as pages',
                      padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
                      onTap: () {
                        if (loaded != null) open(loaded);
                      },
                    ),
                  ),
                ),
            ],
          ),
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
        final List<PostSet> sets =
            loaded ?? [for (int i = 0; i < 3; i++) PostSetGhost(i)];
        if (sets.isEmpty) return const MetaLabel('You have no sets');
        return Skeletonizer(
          enabled: loaded == null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final PostSet set in sets)
                CoverRow(
                  cover: set.postIds.firstOrNull,
                  title: postSetName(set),
                  subtitle: Text(
                    [
                      postSetCountWords(set),
                      if (set.public) 'public',
                    ].join(' · '),
                  ),
                  trailing: set.shortname == picked
                      ? Skeleton.keep(
                          child: Icon(
                            Icons.check,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : null,
                  onTap: () => onPick(set.shortname),
                ),
            ],
          ),
        );
      },
    );
  }
}
