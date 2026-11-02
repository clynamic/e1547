import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/set/set.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class SearchSets extends StatelessWidget {
  const SearchSets({super.key, required this.top, required this.dimmed});

  final SliverTop top;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String? me = client.identity.username;
    final int? userId = client.traits.value.userId;
    if (me == null || userId == null) {
      return body(context, const [PostSetScope.all]);
    }
    return QueryBuilder(
      query: client.sets.useSearch(
        query: PostSetParams(creator: me).toQuery(),
        limit: 1,
      ),
      builder: (context, own) => QueryBuilder(
        query: client.sets.useSearch(query: postSetMaintainerQuery(userId)),
        builder: (context, maintained) => body(context, [
          PostSetScope.all,
          if (own.data?.isNotEmpty ?? false) PostSetScope.mine,
          if (maintained.data?.any((e) => e.creatorId != userId) ?? false)
            PostSetScope.maintained,
        ]),
      ),
    );
  }

  Widget body(BuildContext context, List<PostSetScope> available) {
    final Client client = context.watch<Client>();
    final PostSetParamsController params = context
        .watch<PostSetParamsController>();
    final PostSetScopeController scopes = context
        .watch<PostSetScopeController>();
    final String? me = client.identity.username;
    final int? userId = client.traits.value.userId;
    final bool scoped = available.length > 1;
    final PostSetScope scope = available.contains(scopes.value)
        ? scopes.value
        : PostSetScope.all;
    final InfiniteQuery<List<int>, int> sets = client.sets.usePage(
      query: switch (scope) {
        PostSetScope.all => params.value.toQuery(),
        PostSetScope.mine => params.value.copyWith(creator: me).toQuery(),
        PostSetScope.maintained => postSetMaintainerQuery(userId!),
      },
    );
    Future<void> refresh() => sets.invalidate();

    return FilterControllerProvider<FilterController<PostSet>, PostSet>(
      create: (_) => switch (scope) {
        PostSetScope.maintained => MaintainedPostSetFilter(
          userId: userId!,
          name: params.value.name,
        ),
        _ => VisiblePostSetFilter(userId: userId),
      },
      keys: (_) => [client, scope, params.value.name],
      child: PagedQueryBuilder(
        query: sets,
        getItem: (id) => client.sets.useGet(id: id, vendored: true),
        builder: (context, state) => QueryFilter<PostSet, int>(
          state: state,
          builder: (context, state) {
            return NavBarDock(
              builder: dimmed
                  ? null
                  : (_) => PostSetDock(
                      params: params,
                      sheet: () => postSetSearchSheet(context),
                    ),
              child: LimitedWidthLayout(
                child: TileLayout(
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
                              if (scoped)
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      8,
                                      12,
                                      0,
                                    ),
                                    child: Segments<PostSetScope>(
                                      values: available,
                                      label: (value) => value.label,
                                      selected: scope,
                                      onPick: (value) => scopes.value = value,
                                    ),
                                  ),
                                ),
                              if (scope == PostSetScope.all)
                                SliverBottomInsetPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    8,
                                    8,
                                    8,
                                    defaultListPadding.bottom,
                                  ),
                                  sliver: SliverPostSetGrid(
                                    state: state,
                                    query: sets,
                                  ),
                                )
                              else
                                SliverBottomInsetPadding(
                                  padding: EdgeInsets.only(
                                    top: 8,
                                    bottom: defaultListPadding.bottom,
                                  ),
                                  sliver: SliverPostSetRows(
                                    state: state,
                                    query: sets,
                                    owned: scope == PostSetScope.mine,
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
          },
        ),
      ),
    );
  }
}

class SliverPostSetRows extends StatelessWidget {
  const SliverPostSetRows({
    super.key,
    required this.state,
    required this.query,
    required this.owned,
  });

  final InfiniteQueryStatus<List<PostSet>, int> state;
  final InfiniteQuery<List<int>, int> query;
  final bool owned;

  @override
  Widget build(BuildContext context) => PagedSliverList<int, PostSet>(
    state: state.paging,
    fetchNextPage: query.getNextPage,
    builderDelegate: defaultPagedChildBuilderDelegate(
      onRetry: query.getNextPage,
      itemBuilder: (context, set, index) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: PostSetRow(
          set: set,
          owned: owned,
          onTap: () => openPostSet(context, set),
        ),
      ),
      onLoading: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            CoverRowSkeleton(),
            CoverRowSkeleton(),
            CoverRowSkeleton(),
          ],
        ),
      ),
      onEmpty: const Text('No sets'),
      onError: const Text('Failed to load sets'),
    ),
  );
}
