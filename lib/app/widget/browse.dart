import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class BrowsePage extends StatelessWidget {
  const BrowsePage({super.key});

  @override
  Widget build(BuildContext context) {
    final Settings settings = context.watch<Settings>();
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.follows.useAll(),
      builder: (context, state) => QueryBuilder(
        query: client.follows.usePins(),
        builder: (context, pinState) => ListenableBuilder(
          listenable: Listenable.merge([
            settings.browseFeed,
            settings.popularScale,
            settings.browsePinned,
          ]),
          builder: (context, child) {
            final BrowseFeed feed = settings.browseFeed.value;
            final PopularScale scale = settings.popularScale.value;
            final List<Follow>? follows = pinState.data == null
                ? null
                : state.data;
            final List<Follow> pins = browsePinsOf(
              follows ?? const [],
              pinState.data ?? const [],
            );
            final int? pinned = settings.browsePinned.value;
            final Follow? open = pins.where((e) => e.id == pinned).firstOrNull;
            final bool waiting = follows == null && pinned != null;
            return PickerScaffold(
              header: (picking, onToggle) => BrowseHeader(
                feed: feed,
                scale: scale,
                open: open,
                waiting: waiting,
                picking: picking,
                onToggle: onToggle,
              ),
              picker: (picking, onPicked) => BrowseFeedPicker(
                feed: open == null ? feed : null,
                scale: scale,
                pins: pins,
                open: open,
                searches: savedSearchesOf(follows ?? const []).isNotEmpty,
                picking: picking,
                onPick: (value, scale) {
                  settings.browseFeed.value = value;
                  settings.popularScale.value = scale;
                  settings.browsePinned.value = null;
                  onPicked();
                },
                onPickPin: (follow) {
                  settings.browsePinned.value = follow.id;
                  onPicked();
                },
              ),
              body: (top, picking) => switch (open) {
                final open? => BrowsePosts(
                  key: ValueKey('pin ${open.id} ${open.tags}'),
                  tags: open.tags,
                  top: top,
                  dimmed: picking,
                ),
                _ when waiting => CustomScrollView(slivers: top(null)),
                _ => switch (feed) {
                  BrowseFeed.timeline => BrowseTimeline(
                    top: top,
                    dimmed: picking,
                  ),
                  _ => BrowsePosts(
                    key: ValueKey(browseFeedTags(feed, scale)),
                    tags: browseFeedTags(feed, scale),
                    top: top,
                    dimmed: picking,
                  ),
                },
              },
            );
          },
        ),
      ),
    );
  }
}

class BrowsePosts extends StatelessWidget {
  const BrowsePosts({
    super.key,
    required this.tags,
    required this.top,
    required this.dimmed,
  });

  final String tags;
  final SliverTop top;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return FilterControllerProvider(
      create: (_) => PostFilter(client),
      keys: (_) => [client],
      child: ChangeNotifierProvider(
        create: (_) => PostParamsController(
          initial: PostParams(tags: tags),
          canSearch: false,
        ),
        child: PostResults(top: top, dimmed: dimmed),
      ),
    );
  }
}

class BrowseHeader extends StatelessWidget {
  const BrowseHeader({
    super.key,
    required this.feed,
    required this.scale,
    required this.picking,
    required this.onToggle,
    this.open,
    this.waiting = false,
  });

  final BrowseFeed feed;
  final PopularScale scale;
  final Follow? open;
  final bool waiting;
  final bool picking;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => PickerHeader(
    label: switch (open) {
      final open? => followName(open),
      _ when waiting => loadingWords,
      _ => feed.label,
    },
    subtitle: open == null && !waiting && feed == BrowseFeed.popular
        ? scale.period
        : null,
    picking: picking,
    onToggle: onToggle,
    leading: Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 2, 0),
      child: Transform.translate(
        offset: const Offset(-2, 0),
        child: Image.asset('assets/icon/app/inapp.png', width: 52, height: 52),
      ),
    ),
  );
}

class BrowseFeedPicker extends StatelessWidget {
  const BrowseFeedPicker({
    super.key,
    required this.feed,
    required this.scale,
    required this.picking,
    required this.onPick,
    this.pins = const [],
    this.open,
    this.searches = false,
    this.onPickPin,
  });

  final BrowseFeed? feed;
  final PopularScale scale;
  final List<Follow> pins;
  final Follow? open;
  final bool searches;
  final bool picking;
  final void Function(BrowseFeed feed, PopularScale scale) onPick;
  final ValueChanged<Follow>? onPickPin;

  @override
  Widget build(BuildContext context) => PickerList(
    picking: picking,
    children: [
      for (final BrowseFeed value in BrowseFeed.values)
        BrowseFeedCard(
          feed: value,
          scale: scale,
          selected: value == feed,
          onPick: onPick,
        ),
      if (pins.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'PINNED SAVED SEARCHES',
              style: capsLabelStyle(context),
            ),
          ),
        ),
      for (final Follow follow in pins)
        PickerCard(
          title: followName(follow),
          icon: Icons.push_pin,
          subtitle: follow.title == null
              ? const SizedBox.shrink()
              : Text(follow.tags),
          selected: follow.id == open?.id,
          onTap: () => onPickPin?.call(follow),
        ),
      if (searches)
        PinSavedSearchButton(onTap: () => showBrowsePinsSheet(context)),
    ],
  );
}

class BrowseFeedCard extends StatelessWidget {
  const BrowseFeedCard({
    super.key,
    required this.feed,
    required this.scale,
    required this.selected,
    required this.onPick,
  });

  final BrowseFeed feed;
  final PopularScale scale;
  final bool selected;
  final void Function(BrowseFeed feed, PopularScale scale) onPick;

  @override
  Widget build(BuildContext context) => PickerCard(
    title: feed.label,
    icon: feed.icon,
    subtitle: BrowseFeedSubtitle(feed: feed),
    selected: selected,
    onTap: () => onPick(feed, scale),
    child: feed == BrowseFeed.popular
        ? PopularScalePicker(
            scale: scale,
            onPick: (value) => onPick(BrowseFeed.popular, value),
          )
        : null,
  );
}

class BrowseFeedSubtitle extends StatelessWidget {
  const BrowseFeedSubtitle({super.key, required this.feed});

  final BrowseFeed feed;

  @override
  Widget build(BuildContext context) => switch (feed) {
    BrowseFeed.latest => const SizedBox.shrink(),
    BrowseFeed.popular => const Text('Highest scored in a period'),
    BrowseFeed.hot => const Text('Scoring well right now'),
    BrowseFeed.timeline => QueryBuilder(
      query: context.watch<Client>().follows.useAll(
        query: FollowsQuery(types: [FollowType.update, FollowType.notify]),
      ),
      builder: (context, state) {
        final List<Follow> follows = state.data ?? const [];
        final int unseen = follows.fold(0, (sum, e) => sum + (e.unseen ?? 0));
        return Text(
          [
            if (follows.isEmpty) 'No tags',
            if (follows.isNotEmpty) '${follows.length} subscribed tags',
            if (unseen > 0) '$unseen new',
          ].join(' · '),
        );
      },
    ),
  };
}

class PopularScalePicker extends StatelessWidget {
  const PopularScalePicker({
    super.key,
    required this.scale,
    required this.onPick,
  });

  final PopularScale scale;
  final ValueChanged<PopularScale> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: theme.canvasColor,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      ),
      child: Row(
        spacing: 4,
        children: [
          for (final PopularScale value in PopularScale.values)
            Expanded(
              child: Material(
                color: value == scale
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                child: InkWell(
                  onTap: () => onPick(value),
                  borderRadius: BorderRadius.circular(
                    AppStyle.of(context).smallRadius,
                  ),
                  child: SizedBox(
                    height: 32,
                    child: Center(
                      child: Text(
                        value.label,
                        style: TextStyle(
                          fontSize: 13,
                          color: value == scale
                              ? theme.colorScheme.primary
                              : dimTextColor(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
