import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/set/set.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final Settings settings = context.watch<Settings>();
    return FilterControllerProvider(
      create: (_) => PostFilter(client),
      keys: (_) => [client],
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PostParamsController()),
          ChangeNotifierProvider(create: (_) => PostDisplayController()),
          ChangeNotifierProvider(create: (_) => PoolParamsController()),
          ChangeNotifierProvider(create: (_) => PostSetParamsController()),
          ChangeNotifierProvider(create: (_) => PostSetScopeController()),
          ChangeNotifierProvider(create: (_) => ForumSearchController()),
        ],
        child: ListenableBuilder(
          listenable: settings.searchKind,
          builder: (context, child) {
            final SearchKind kind = settings.searchKind.value;
            return PickerScaffold(
              header: (picking, onToggle) => PickerHeader(
                label: kind.label,
                picking: picking,
                onToggle: onToggle,
              ),
              picker: (picking, onPicked) => SearchKindPicker(
                kind: kind,
                picking: picking,
                onPick: (value) {
                  settings.searchKind.value = value;
                  onPicked();
                },
              ),
              body: (top, picking) => switch (kind) {
                SearchKind.posts => PostResults(top: top, dimmed: picking),
                SearchKind.pools => SearchPools(top: top, dimmed: picking),
                SearchKind.sets => SearchSets(top: top, dimmed: picking),
                SearchKind.forum => SearchForum(top: top, dimmed: picking),
              },
            );
          },
        ),
      ),
    );
  }
}

class SearchKindPicker extends StatelessWidget {
  const SearchKindPicker({
    super.key,
    required this.kind,
    required this.picking,
    required this.onPick,
  });

  final SearchKind kind;
  final bool picking;
  final ValueChanged<SearchKind> onPick;

  @override
  Widget build(BuildContext context) => PickerList(
    picking: picking,
    children: [
      for (final SearchKind value in SearchKind.values)
        PickerCard(
          title: value.label,
          icon: value.icon,
          subtitle: Text(value.description),
          selected: value == kind,
          onTap: () => onPick(value),
        ),
    ],
  );
}
