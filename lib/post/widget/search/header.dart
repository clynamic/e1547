import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

List<String> postSearchTerms(String? tags) =>
    splitQueryTerms((tags ?? '').split(RegExp(r'\s+')));

bool isOwnFavorites(String? tags, String? username) {
  final List<String> terms = postSearchTerms(tags);
  return terms.length == 1 &&
      terms.single.startsWith('fav:') &&
      isOwnFavoritesName(terms.single.substring('fav:'.length), username);
}

class PostSearchHeader extends StatelessWidget {
  const PostSearchHeader({super.key, required this.onChip, this.selected});

  final ValueChanged<int> onChip;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final PostParamsController params = context.watch<PostParamsController>();
    final PostFilter filter = context.watch<PostFilter>();
    final List<String> terms = postSearchTerms(params.value.tags);
    return TagPreviewBuilder(
      terms: terms,
      builder: (context, previews) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 20,
            16,
            14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              PostSearchTitle(tags: params.value.tags),
              ListenableBuilder(
                listenable: filter,
                builder: (context, child) => Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (int index, String term) in terms.indexed)
                      if (groupMembers(term).isNotEmpty)
                        QueryGroupFrame(
                          term: term,
                          selected: index == selected,
                          onTap: () => onChip(index),
                          chip: (member, name) => QueryChip(
                            term: name,
                            dense: true,
                            selected: false,
                            preview: previews.of(name),
                            onTap: () => onChip(index),
                          ),
                        )
                      else
                        QueryChip(
                          term: term,
                          dense: true,
                          selected: index == selected,
                          preview: previews.of(term),
                          onTap: () => onChip(index),
                        ),
                    if (filter.denying && filter.blockedCount > 0)
                      HiddenChip(
                        count: filter.blockedCount,
                        onTap: () => showHiddenPostsSheet(context, filter),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class PostSearchTitle extends StatelessWidget {
  const PostSearchTitle({super.key, required this.tags});

  final String? tags;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final List<String> terms = postSearchTerms(tags);
    final ThemeData theme = Theme.of(context);
    Widget title(String text, [IconData? icon, Color? color]) => Row(
      spacing: 10,
      children: [
        if (icon != null)
          Icon(icon, size: 26, color: color ?? theme.colorScheme.primary),
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 28, height: 36 / 28),
          ),
        ),
      ],
    );
    if (terms.isEmpty) return title('All posts');
    if (isOwnFavorites(tags, client.identity.username)) {
      return title('Favorites');
    }
    final String? uploader = TagMap(tags)['user'];
    if (uploader != null) {
      return title(
        uploader == client.identity.username
            ? 'Uploads'
            : "$uploader's Uploads",
      );
    }
    final String query = TagMap(tags).toString();
    final int? pool = terms.length == 1 ? poolIdOf(terms.single) : null;
    return QueryBuilder(
      query: client.follows.useAll(),
      builder: (context, state) {
        final Follow? follow = (state.data ?? const <Follow>[])
            .where((e) => TagMap(e.tags).toString() == query)
            .firstOrNull;
        if (pool != null) {
          return QueryBuilder(
            query: client.pools.useGet(id: pool),
            builder: (context, state) {
              final Pool? value = state.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  title(
                    value == null ? 'pool #$pool' : tagToName(value.name),
                    Icons.photo_library,
                    TagCategory.general.colorFor(theme.brightness),
                  ),
                  if (value != null)
                    Text(
                      poolSubtitle(value),
                      style: TextStyle(
                        fontSize: 14,
                        color: dimTextColor(context),
                      ),
                    )
                  else
                    const LoadingWords(fontSize: 14),
                ],
              );
            },
          );
        }
        if (follow == null) return title('Search');
        return title(follow.name, follow.icon);
      },
    );
  }
}

class PostTagPanel extends StatelessWidget {
  const PostTagPanel({
    super.key,
    required this.term,
    required this.onChange,
    required this.onRemove,
  });

  final String term;
  final ValueChanged<String> onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String name = tagWithoutPrefix(term);
    return TagPreviewBuilder(
      terms: [term],
      builder: (context, previews) {
        final TagPreview? preview = previews.of(term);
        final TagCategory? category = TagCategory.byId(preview?.category);
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppStyle.of(context).line),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                child: Row(
                  spacing: 8,
                  children: [
                    Container(
                      width: 2,
                      height: 14,
                      decoration: BoxDecoration(
                        color: tagMarkColor(theme, term, preview: preview),
                        borderRadius: BorderRadius.circular(
                          AppStyle.of(context).markRadius,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        metaWords(name) ??
                            groupMemberWords(term) ??
                            name.replaceAll('_', ' '),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    if (preview?.postCount case final int count?
                        when category != null)
                      Text(
                        '${category.name[0].toUpperCase()}'
                        '${category.name.substring(1)} · '
                        '${NumberFormat.compact().format(count)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: dimTextColor(context),
                        ),
                      ),
                  ],
                ),
              ),
              QueryChipActions(
                term: term,
                onChange: onChange,
                onRemove: onRemove,
              ),
            ],
          ),
        );
      },
    );
  }
}
