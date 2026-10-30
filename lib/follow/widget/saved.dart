import 'package:collection/collection.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

String? unseenWords(Iterable<Follow> follows) {
  final List<int> counts = follows
      .where((e) => e.isTracked)
      .map((e) => e.unseen ?? 0)
      .where((e) => e > 0)
      .toList();
  if (counts.isEmpty) return null;
  final bool capped = counts.any((e) => e >= followRefreshAmount);
  return '${counts.sum}${capped ? '+' : ''} new';
}

class SavedSearchesPage extends StatelessWidget {
  const SavedSearchesPage({super.key, this.onTimeline});

  final VoidCallback? onTimeline;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return Scaffold(
      body: QueryBuilder(
        query: client.follows.useAll(),
        builder: (context, state) {
          final List<Follow> follows = state.data ?? const [];
          final List<Follow> searches = [
            ...follows.where((e) => !e.isTracked),
            ...follows.where((e) => e.isTracked && !e.isSubscription),
          ];
          final List<Follow> subscriptions = follows
              .where((e) => e.isSubscription)
              .toList();
          final bool unseen = unseenWords(follows) != null;
          return CustomScrollView(
            primary: true,
            slivers: [
              SliverToBoxAdapter(
                child: PageTitle(
                  title: 'Saved searches',
                  subtitle: state.data != null
                      ? '${searches.length} searches'
                      : null,
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final Follow follow in searches)
                        SavedSearchRow(follow: follow),
                      if (onTimeline != null && subscriptions.isNotEmpty)
                        LinkRow(
                          icon: Icons.person_add,
                          iconSize: 22,
                          iconColor: Theme.of(context).colorScheme.primary,
                          title: const Text('Timeline'),
                          subtitle: '${subscriptions.length} subscribed tags',
                          badge: unseenWords(subscriptions),
                          onTap: onTimeline,
                        ),
                      if (unseen)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(color: AppStyle.of(context).line),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(46, 4, 16, 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () =>
                                    client.follows.markAllSeen(null),
                                child: const Text('Mark all as seen'),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class SavedSearchRow extends StatelessWidget {
  const SavedSearchRow({super.key, required this.follow});

  final Follow follow;

  @override
  Widget build(BuildContext context) => LinkRow(
    icon: follow.icon,
    iconSize: 22,
    iconColor: follow.isTracked
        ? Theme.of(context).colorScheme.primary
        : dimTextColor(context, lowTextOpacity),
    title: SavedSearchName(follow: follow),
    subtitle: follow.tags,
    badge: unseenWords([follow]),
    onTap: () => openFollow(context, follow),
    onLongPress: () => showSavedSearchSheet(context, follow),
  );
}

class SavedSearchName extends StatelessWidget {
  const SavedSearchName({super.key, required this.follow});

  final Follow follow;

  @override
  Widget build(BuildContext context) => switch (follow.title) {
    final String title => Text(title),
    null => Text(
      'Unnamed',
      style: TextStyle(
        fontStyle: FontStyle.italic,
        color: dimTextColor(context),
      ),
    ),
  };
}

Future<void> showSavedSearchSheet(BuildContext context, Follow follow) =>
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
      builder: (context) => SavedSearchSheet(id: follow.id),
    );

class SavedSearchSheet extends StatelessWidget {
  const SavedSearchSheet({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.follows.useGet(id: id),
      builder: (context, state) {
        final Follow? follow = state.data;
        if (follow == null) return const SizedBox(height: 120);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetGrip(padding: EdgeInsets.all(12)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      DefaultTextStyle.merge(
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                        child: SavedSearchName(follow: follow),
                      ),
                      Text(
                        follow.tags,
                        style: TextStyle(
                          fontSize: 14,
                          color: dimTextColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppStyle.of(context).line),
                SheetSwitch(
                  icon: Icons.visibility,
                  title: 'Track new posts',
                  subtitle: follow.isTracked
                      ? unseenWords([follow]) ?? 'Nothing new'
                      : null,
                  value: follow.isTracked,
                  onChanged: (value) => client.follows.update(
                    id: follow.id,
                    type: value ? FollowType.update : FollowType.bookmark,
                  ),
                ),
                if (PlatformCapabilities.hasNotifications && follow.isTracked)
                  SheetSwitch(
                    icon: Icons.notifications,
                    title: 'Notify',
                    subtitle: 'On this device',
                    value: follow.type == FollowType.notify,
                    onChanged: (value) => client.follows.update(
                      id: follow.id,
                      type: value ? FollowType.notify : FollowType.update,
                    ),
                  ),
                SheetAction(
                  icon: Icons.edit,
                  title: 'Edit name and query',
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => SavedSearchEditDialog(follow: follow),
                  ),
                ),
                SheetAction(
                  icon: Icons.delete,
                  title: 'Delete',
                  color: excludedTermColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    client.follows.delete(follow.id);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SheetSwitch extends StatelessWidget {
  const SheetSwitch({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!value),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 20, 4),
        child: Row(
          spacing: 16,
          children: [
            Icon(icon, size: 22, color: dimTextColor(context)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16)),
                  if (subtitle case final subtitle?)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: dimTextColor(context),
                      ),
                    ),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    ),
  );
}

class SheetAction extends StatelessWidget {
  const SheetAction({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          spacing: 16,
          children: [
            Icon(icon, size: 22, color: color ?? dimTextColor(context)),
            Text(title, style: TextStyle(fontSize: 16, color: color)),
          ],
        ),
      ),
    ),
  );
}

class SavedSearchEditDialog extends StatefulWidget {
  const SavedSearchEditDialog({super.key, required this.follow});

  final Follow follow;

  @override
  State<SavedSearchEditDialog> createState() => _SavedSearchEditDialogState();
}

class _SavedSearchEditDialogState extends State<SavedSearchEditDialog> {
  late final TextEditingController name = TextEditingController(
    text: widget.follow.title,
  );
  late final TextEditingController query = TextEditingController(
    text: widget.follow.tags,
  );

  @override
  void dispose() {
    name.dispose();
    query.dispose();
    super.dispose();
  }

  void save() {
    final String tags = query.text.trim();
    if (tags.isEmpty) return;
    context.read<Client>().follows.update(
      id: widget.follow.id,
      title: name.text.trim(),
      tags: tags == widget.follow.tags ? null : tags,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit saved search'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        TextField(
          controller: query,
          decoration: const InputDecoration(labelText: 'Query'),
          onSubmitted: (_) => save(),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: Navigator.of(context).pop,
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: save, child: const Text('Save')),
    ],
  );
}
