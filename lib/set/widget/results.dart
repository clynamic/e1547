import 'package:e1547/client/client.dart';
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
    final PostSetParamsController params = context
        .watch<PostSetParamsController>();
    final InfiniteQuery<List<int>, int> everyone = client.sets.usePage(
      query: params.value.toQuery(),
    );
    Future<void> refresh() => everyone.invalidate();

    return FilterControllerProvider<VisiblePostSetFilter, PostSet>(
      create: (_) => VisiblePostSetFilter(userId: client.traits.value.userId),
      keys: (_) => [client],
      child: PagedQueryBuilder(
        query: everyone,
        getItem: (id) => client.sets.useGet(id: id, vendored: true),
        builder: (context, state) => QueryFilter<PostSet, int>(
          state: state,
          builder: (context, state) {
            return NavBarDock(
              builder: dimmed
                  ? null
                  : (_) => PostSetDock(
                      params: params,
                      onOpen: (transition) => showPostSetSearchSheet(
                        context,
                        transition: transition,
                      ),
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
                          sliver: SliverBottomInsetPadding(
                            padding: EdgeInsets.fromLTRB(
                              8,
                              8,
                              8,
                              defaultListPadding.bottom,
                            ),
                            sliver: SliverPostSetGrid(
                              state: state,
                              query: everyone,
                            ),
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
