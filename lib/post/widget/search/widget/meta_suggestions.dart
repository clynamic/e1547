import 'package:e1547/client/client.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';

const List<MetaOrder> suggestedOrders = [
  MetaOrder.score,
  MetaOrder.favorites,
  MetaOrder.newest,
  MetaOrder.bumped,
  MetaOrder.random,
  MetaOrder.comments,
  MetaOrder.resolution,
  MetaOrder.filesize,
  MetaOrder.duration,
  MetaOrder.hot,
];

const List<DatePreset> suggestedDates = [
  DatePreset.today,
  DatePreset.week,
  DatePreset.month,
];

bool suggestionMatches(String value, String typed, [String? words]) =>
    value.toLowerCase().startsWith(typed) ||
    (words?.toLowerCase().startsWith(typed) ?? false);

List<Widget> metaNameSuggestions({
  required String prefix,
  required String search,
  required ValueSetter<String> onType,
}) => [
  if (search.isNotEmpty)
    for (final MapEntry(key: name, value: words) in metaNames.entries)
      if (name.startsWith(search))
        MetaSuggestionRow(
          typed: '$prefix$search',
          label: '$prefix$name:',
          words: words,
          onTap: () => onType('$prefix$name:'),
        ),
];

List<Widget> orderSuggestions({
  required String prefix,
  required String value,
  required ValueSetter<String> onPick,
}) => [
  for (final bool lowest in [false, true])
    for (final MetaOrder order in suggestedOrders)
      if (!lowest || order.directed)
        if (suggestionMatches(
          order.value(lowest: lowest),
          value,
          order.words(lowest: lowest),
        ))
          MetaSuggestionRow(
            typed: '${prefix}order:$value',
            label: '${prefix}order:${order.value(lowest: lowest)}',
            words: order.words(lowest: lowest),
            onTap: () =>
                onPick('${prefix}order:${order.value(lowest: lowest)}'),
          ),
];

List<Widget> ratingSuggestions({
  required String prefix,
  required String value,
  required ValueSetter<String> onPick,
}) => [
  for (final MapEntry(key: key, value: word) in ratingNames.entries)
    if (suggestionMatches(key, value, word))
      MetaSuggestionRow(
        typed: '${prefix}rating:$value',
        label: '${prefix}rating:$key',
        words: word,
        onTap: () => onPick('${prefix}rating:$key'),
      ),
];

List<Widget> dateSuggestions({
  required String prefix,
  required String value,
  required ValueSetter<String> onPick,
  VoidCallback? onBuild,
}) => [
  if (onBuild != null)
    SuggestionAction(label: 'Pick dates', icon: Icons.tune, onTap: onBuild),
  for (final DatePreset preset in suggestedDates)
    if (suggestionMatches(preset.value, value, preset.label))
      MetaSuggestionRow(
        typed: '${prefix}date:$value',
        label: '${prefix}date:${preset.value}',
        words: preset.label,
        onTap: () => onPick('${prefix}date:${preset.value}'),
      ),
];

class FavSuggestions extends StatelessWidget {
  const FavSuggestions({
    super.key,
    required this.prefix,
    required this.value,
    required this.onPick,
  });

  final String prefix;
  final String value;
  final ValueSetter<String> onPick;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String? me = client.identity.username;
    final String typed = '${prefix}fav:$value';
    MetaSuggestionRow row(String name, Widget avatar, {String? words}) =>
        MetaSuggestionRow(
          typed: typed,
          label: '${prefix}fav:$name',
          words: words,
          leading: avatar,
          onTap: () => onPick('${prefix}fav:$name'),
        );
    final Widget? you = me != null && suggestionMatches(me, value)
        ? SuggestionSection(
            label: 'You',
            children: [
              row(
                me,
                ValueListenableBuilder(
                  valueListenable: client.traits,
                  builder: (context, traits, child) => Avatar(
                    traits.avatar,
                    radius: suggestionAvatarSize / 2,
                    borderRadius: BorderRadius.circular(
                      AppStyle.of(context).smallRadius,
                    ),
                  ),
                ),
                words: 'Your favourites',
              ),
            ],
          )
        : null;
    if (!userLookupReady(value)) return SuggestionList(children: [?you]);
    return QueryBuilder(
      query: client.users.useSearch(name: value),
      builder: (context, state) {
        final List<PartialUser> people = [
          for (final PartialUser user in state.data ?? const <PartialUser>[])
            if (user.name != me) user,
        ];
        return SuggestionList(
          children: [
            ?you,
            if (people.isNotEmpty)
              SuggestionSection(
                label: 'People',
                children: [
                  for (final PartialUser user in people.take(
                    searchSheetEntries - 1,
                  ))
                    row(
                      user.name,
                      UserAvatar(
                        id: user.avatarId,
                        userId: user.id,
                        hasCroppedAvatar: user.hasCroppedAvatar,
                        radius: suggestionAvatarSize / 2,
                        borderRadius: BorderRadius.circular(
                          AppStyle.of(context).smallRadius,
                        ),
                        onTap: () => onPick('${prefix}fav:${user.name}'),
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

int? poolIdOfLink(String link) => switch (Uri.parse(link).pathSegments) {
  ['pools', final String id] => int.tryParse(id),
  _ => null,
};

class PoolMetaSuggestions extends StatelessWidget {
  const PoolMetaSuggestions({
    super.key,
    required this.prefix,
    required this.value,
    required this.onPick,
  });

  final String prefix;
  final String value;
  final ValueSetter<String> onPick;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String typed = '${prefix}pool:$value';
    final String name = value.replaceAll('_', ' ');
    Widget row(Pool pool) => MetaSuggestionRow(
      typed: typed,
      label: '${prefix}pool:${tagToName(pool.name)}',
      words: poolSubtitle(pool),
      leading: SizedBox(
        width: 28,
        height: 36,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: PostCover(id: pool.postIds.firstOrNull),
        ),
      ),
      onTap: () => onPick('${prefix}pool:${pool.id}'),
    );
    return QueryBuilder(
      query: client.histories.useRecentItems(type: HistoryType.pools),
      builder: (context, history) => QueryBuilder(
        query: client.pools.useSearch(
          query: PoolParams(name: value.isEmpty ? null : value).toQuery(),
        ),
        builder: (context, search) => LastValue<List<Pool>>(
          value: search.data,
          builder: (context, pools) {
            final List<int> yours = {
              for (final History entry in history.data ?? const <History>[])
                if (poolIdOfLink(entry.link) case final int id
                    when (entry.title ?? '')
                        .replaceAll('_', ' ')
                        .toLowerCase()
                        .contains(name))
                  id,
            }.take(2).toList();
            final List<Pool> recent = [
              for (final Pool pool in pools ?? const <Pool>[])
                if (!yours.contains(pool.id)) pool,
            ].take(searchSheetEntries - yours.length).toList();
            return SuggestionList(
              children: [
                if (yours.isNotEmpty)
                  SuggestionSection(
                    label: 'Yours',
                    children: [
                      for (final int id in yours)
                        QueryBuilder(
                          query: client.pools.useGet(id: id),
                          builder: (context, state) => switch (state.data) {
                            final Pool pool => row(pool),
                            null => const SizedBox.shrink(),
                          },
                        ),
                    ],
                  ),
                if (recent.isNotEmpty)
                  SuggestionSection(
                    label: 'Recently updated',
                    children: [for (final Pool pool in recent) row(pool)],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

const double suggestionAvatarSize = 28;

class MetaSuggestionRow extends StatelessWidget {
  const MetaSuggestionRow({
    super.key,
    required this.typed,
    required this.label,
    required this.onTap,
    this.words,
    this.leading,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final String typed;
  final String label;
  final String? words;
  final Widget? leading;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String prefix = termPrefix(label);
    final String body = label.substring(prefix.length);
    final String entered = typed
        .substring(termPrefix(typed).length)
        .toLowerCase();
    int matched = 0;
    while (matched < body.length &&
        matched < entered.length &&
        body[matched].toLowerCase() == entered[matched]) {
      matched++;
    }
    final int named = body.indexOf(':') + 1;
    final int rest = matched > named ? matched : named;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppStyle.of(context).line)),
          ),
          child: Row(
            spacing: 12,
            children: [
              leading ??
                  Container(
                    width: 2,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.grey,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          if (prefix.isNotEmpty)
                            TextSpan(
                              text: termPrefixLabel(prefix),
                              style: TextStyle(color: termPrefixColor(prefix)),
                            ),
                          TextSpan(
                            text: body.substring(0, matched),
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          TextSpan(
                            text: body.substring(matched, rest),
                            style: TextStyle(color: dimTextColor(context)),
                          ),
                          TextSpan(text: body.substring(rest)),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15),
                    ),
                    if (words case final String words)
                      Text(
                        words,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: dimTextColor(context),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SuggestionAction extends StatelessWidget {
  const SuggestionAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppStyle.of(context).line)),
          ),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SuggestionSection extends StatelessWidget {
  const SuggestionSection({
    super.key,
    required this.label,
    required this.children,
  });

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(label.toUpperCase(), style: capsLabelStyle(context)),
      ),
      ...children.reversed,
    ],
  );
}
