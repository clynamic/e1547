import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/set/set.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PostSearchSuggestions extends StatefulWidget {
  const PostSearchSuggestions({
    super.key,
    required this.typed,
    required this.onPick,
    this.onType,
    this.onBuild,
  });

  final String typed;
  final ValueSetter<String> onPick;
  final ValueSetter<String>? onType;
  final ValueSetter<MetaKind>? onBuild;

  @override
  State<PostSearchSuggestions> createState() => _PostSearchSuggestionsState();
}

class _PostSearchSuggestionsState extends State<PostSearchSuggestions> {
  List<Tag>? shownTags;

  @override
  Widget build(BuildContext context) {
    final String typed = widget.typed;
    final ValueSetter<String> onPick = widget.onPick;
    final Client client = context.watch<Client>();
    final String prefix = typed.startsWith('-') || typed.startsWith('~')
        ? typed[0]
        : '';
    final String search = typed.substring(prefix.length).toLowerCase();
    final int colon = search.indexOf(':');
    final String value = search.substring(colon + 1);
    switch (colon == -1 ? null : search.substring(0, colon)) {
      case 'pool':
        return PoolMetaSuggestions(
          prefix: prefix,
          value: value,
          onPick: onPick,
        );
      case 'set':
        return PostSetSuggestions(
          params: PostSetParams(name: value.isEmpty ? null : value),
          tagged: true,
          onPick: (set) => onPick('${prefix}set:${set.shortname}'),
        );
      case 'rating':
        return SuggestionList(
          children: ratingSuggestions(
            prefix: prefix,
            value: value,
            onPick: onPick,
          ),
        );
      case 'order':
        return SuggestionList(
          children: orderSuggestions(
            prefix: prefix,
            value: value,
            onPick: onPick,
          ),
        );
      case 'date':
        return SuggestionList(
          children: dateSuggestions(
            prefix: prefix,
            value: value,
            onPick: onPick,
            onBuild: switch (widget.onBuild) {
              final onBuild? => () => onBuild(MetaKind.date),
              null => null,
            },
          ),
        );
      case 'fav':
        return FavSuggestions(prefix: prefix, value: value, onPick: onPick);
    }
    return QueryBuilder(
      query: client.tags.useAutocomplete(search: search),
      builder: (context, tags) => QueryBuilder(
        query: client.histories.useRecentSearches(type: HistoryType.posts),
        builder: (context, history) => QueryBuilder(
          query: client.follows.useAll(),
          builder: (context, follows) {
            if (tags.data != null || tags.isError) shownTags = tags.data;
            final Set<String> searches = {};
            final List<Widget> recent = [];
            for (final History entry in history.data ?? const <History>[]) {
              final String? tags = postSearchTags(entry);
              if (tags == null || !tags.contains(search)) continue;
              if (!searches.add(tags)) continue;
              recent.add(
                SuggestionRow(
                  label: tags,
                  meta: 'Recent',
                  icon: Icons.history,
                  query: true,
                  onTap: () => onPick(tags),
                ),
              );
            }
            final List<Widget> saved = [
              for (final Follow follow in follows.data ?? const <Follow>[])
                if (follow.tags.contains(search))
                  SuggestionRow(
                    label: follow.tags,
                    meta: 'Saved',
                    icon: Icons.bookmark,
                    query: true,
                    onTap: () => onPick(follow.tags),
                  ),
            ];
            return SuggestionList(
              children: [
                if ((colon, widget.onType) case (-1, final onType?))
                  ...metaNameSuggestions(
                    prefix: prefix,
                    search: search,
                    onType: onType,
                  ),
                for (final Tag tag in shownTags ?? const <Tag>[])
                  SuggestionRow(
                    label: '$prefix${tag.name}',
                    meta: NumberFormat.compact().format(tag.count),
                    stripe: tagMarkColor(
                      Theme.of(context),
                      tag.name,
                      category: TagCategory.byId(tag.category),
                    ),
                    onTap: () => onPick('$prefix${tag.name}'),
                  ),
                ...recent.take(2),
                ...saved.take(2),
              ],
            );
          },
        ),
      ),
    );
  }
}

class SuggestionList extends StatelessWidget {
  const SuggestionList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children.take(searchSheetEntries).toList().reversed.toList(),
  );
}

class SuggestionRow extends StatelessWidget {
  const SuggestionRow({
    super.key,
    required this.label,
    required this.meta,
    required this.onTap,
    this.stripe,
    this.icon,
    this.query = false,
  });

  final String label;
  final String meta;
  final VoidCallback onTap;
  final Color? stripe;
  final IconData? icon;
  final bool query;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String prefix = termPrefix(label);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 20,
                child: icon != null
                    ? Icon(icon, size: 18, color: dimTextColor(context))
                    : Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 3,
                          height: 20,
                          color:
                              stripe ??
                              theme.colorScheme.onSurface.withValues(
                                alpha: 0.38,
                              ),
                        ),
                      ),
              ),
              Expanded(
                child: query
                    ? QueryLine(query: label)
                    : Text.rich(
                        TextSpan(
                          children: [
                            if (prefix.isNotEmpty)
                              TextSpan(
                                text: termPrefixLabel(prefix),
                                style: TextStyle(
                                  color: termPrefixColor(prefix),
                                ),
                              ),
                            TextSpan(
                              text: label
                                  .substring(prefix.length)
                                  .replaceAll('_', ' '),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                        ),
                      ),
              ),
              Text(
                meta,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: dimTextColor(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
