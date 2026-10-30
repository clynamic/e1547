import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:relative_time/relative_time.dart';

String? postSearchTags(History entry) =>
    Uri.tryParse(entry.link)?.queryParameters['tags']?.trim();

class RecentPostSearches extends StatelessWidget {
  const RecentPostSearches({super.key, required this.onPick, this.onAll});

  final ValueSetter<String> onPick;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.histories.useRecentSearches(type: HistoryType.posts),
      builder: (context, state) {
        final Map<String, History> searches = {};
        for (final History entry in state.data ?? const <History>[]) {
          final String? tags = postSearchTags(entry);
          if (tags == null || tags.isEmpty) continue;
          searches.putIfAbsent(tags, () => entry);
        }
        final List<MapEntry<String, History>> newest = searches.entries
            .take(searchSheetEntries)
            .toList();
        if (newest.isEmpty) return const SizedBox.shrink();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onAll != null)
              SheetLink(label: 'All searches in History', onTap: onAll!),
            for (final MapEntry(key: tags, value: entry) in newest.reversed)
              SheetEntry(
                icon: Icons.history,
                onTap: () => onPick(tags),
                trailing: Text(entry.visitedAt.relativeTime(context)),
                child: QueryLine(query: tags),
              ),
          ],
        );
      },
    );
  }
}

class SavedPostSearches extends StatelessWidget {
  const SavedPostSearches({super.key, required this.onPick});

  final ValueSetter<String> onPick;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final ThemeData theme = Theme.of(context);
    return QueryBuilder(
      query: client.follows.useAll(),
      builder: (context, state) {
        final List<Follow> follows = (state.data ?? const <Follow>[])
            .take(searchSheetEntries)
            .toList();
        if (follows.isEmpty) return const SizedBox.shrink();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final Follow follow in follows)
              SheetEntry(
                icon: follow.type.icon,
                onTap: () => onPick(follow.tags),
                trailing: (follow.unseen ?? 0) > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          '${follow.unseen}',
                          style: TextStyle(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    if (follow.title != null) Text(follow.title!),
                    QueryLine(query: follow.tags),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
