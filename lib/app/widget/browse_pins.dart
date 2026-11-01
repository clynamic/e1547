import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

TextStyle capsLabelStyle(BuildContext context) => TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  letterSpacing: 0.4,
  color: dimTextColor(context),
);

bool followMatches(Follow follow, String filter) {
  final String needle = filter.trim().toLowerCase();
  if (needle.isEmpty) return true;
  return [
    follow.title ?? '',
    follow.tags,
  ].any((e) => e.toLowerCase().contains(needle));
}

Future<void> showBrowsePinsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppStyle.of(context).largeRadius),
        ),
      ),
      builder: (context) => const BrowsePinsSheet(),
    );

class BrowsePinsSheet extends StatefulWidget {
  const BrowsePinsSheet({super.key});

  @override
  State<BrowsePinsSheet> createState() => _BrowsePinsSheetState();
}

class _BrowsePinsSheetState extends State<BrowsePinsSheet> {
  String filter = '';

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final MediaQueryData media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.8),
          child: QueryBuilder(
            query: client.follows.useAll(),
            builder: (context, state) {
              final List<Follow> searches = savedSearchesOf(
                state.data ?? const [],
              );
              final List<Follow> shown = searches
                  .where((e) => followMatches(e, filter))
                  .toList();
              return QueryBuilder(
                query: client.follows.usePins(),
                builder: (context, pins) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetGrip(padding: EdgeInsets.all(12)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Text(
                        'SHOWN IN BROWSE',
                        style: capsLabelStyle(context),
                      ),
                    ),
                    Flexible(
                      child: SheetScroll(
                        child: ListView(
                          primary: false,
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          children: [
                            for (final Follow follow in shown)
                              BrowsePinRow(
                                follow: follow,
                                pinned: pins.data?.contains(follow.id) ?? false,
                                onChanged: (value) =>
                                    client.follows.pin(follow.id, value),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                      child: TextField(
                        onChanged: (value) => setState(() => filter = value),
                        style: const TextStyle(fontSize: 15),
                        decoration: InputDecoration(
                          hintText:
                              'Filter ${countWords(searches.length, 'saved search', 'saved searches')}',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          filled: true,
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppStyle.of(context).largeRadius,
                            ),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class BrowsePinRow extends StatelessWidget {
  const BrowsePinRow({
    super.key,
    required this.follow,
    required this.pinned,
    required this.onChanged,
  });

  final Follow follow;
  final bool pinned;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!pinned),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppStyle.of(context).line)),
        ),
        child: Row(
          spacing: 14,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  DefaultTextStyle.merge(
                    style: const TextStyle(fontSize: 16),
                    child: SavedSearchName(follow: follow),
                  ),
                  QueryLine(query: follow.tags),
                ],
              ),
            ),
            SquareTick(value: pinned),
          ],
        ),
      ),
    );
  }
}

class SquareTick extends StatelessWidget {
  const SquareTick({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AnimatedContainer(
      duration: quickDuration,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: value ? theme.colorScheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        border: value
            ? null
            : Border.all(color: AppStyle.of(context).outline, width: 2),
      ),
      child: value
          ? Icon(Icons.check, size: 18, color: theme.colorScheme.onPrimary)
          : null,
    );
  }
}

class PinSavedSearchButton extends StatelessWidget {
  const PinSavedSearchButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppStyle.of(context).largeRadius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            spacing: 10,
            children: [
              Icon(Icons.add, size: 20, color: accent),
              Text(
                'Pin a saved search',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
