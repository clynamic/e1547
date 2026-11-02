import 'package:dio/dio.dart';
import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/markup/markup.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/ticket/ticket.dart';
import 'package:e1547/traits/traits.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

String userJoinedWords(UserStats stats) => [
  ?stats.levelString,
  if (stats.createdAt case final DateTime joined)
    'joined ${DateFormat.yMMMd('en_US').format(joined)}',
].join(' · ');

const int userStripTiles = 4;

const double userStripHeight = 96;

bool hidesFavorites(Object? error) =>
    error is DioException && error.response?.statusCode == 403;

class UserPage extends StatelessWidget {
  const UserPage({super.key, required this.user, this.summary});

  final User user;
  final UserSummary? summary;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final UserStats? stats = user.stats;
    final PostParams uploads = PostParams(tags: 'user:${user.name}');
    final PostParams favorites = PostParams(tags: 'fav:${user.name}');
    void open(PostParams params) => Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => PostsPage(params: params)));
    final UserSummary header = summary ?? user;
    final bool ghost = user is Ghost;
    Widget page(bool hidden) => Scaffold(
      body: LargeTitleScrollView(
        title: header.name,
        mark: Skeleton.keep(
          keep: header is! Ghost,
          child: UserAvatar(
            id: header.avatarId,
            userId: header.id,
            hasCroppedAvatar: header.hasCroppedAvatar,
            radius: largeTitleMarkSize / 2,
          ),
        ),
        subtitle: stats == null ? null : Text(userJoinedWords(stats)),
        actions: [
          ShareAnchor(
            builder: (context) => IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share),
              onPressed: () => Share.text(context, client.withHost(user.link)),
            ),
          ),
          UserProfileActions(user: user),
        ],
        slivers: [
          SliverBottomInsetPadding(
            sliver: SliverList.list(
              children: [
                UserCounts(
                  counts: [
                    userCount(
                      'Uploads',
                      stats?.postUploadCount,
                      onTap: () => open(uploads),
                    ),
                    userCount(
                      'Favorites',
                      stats?.favoriteCount,
                      hidden: hidden,
                      onTap: () => open(favorites),
                    ),
                    userCount('Comments', stats?.commentCount),
                  ],
                ),
                if (user.about?.bio case final String bio
                    when bio.trim().isNotEmpty)
                  UserSection(label: 'About', child: DText(bio.trim())),
                if (user.about?.comission case final String art
                    when art.trim().isNotEmpty)
                  UserSection(label: 'Commissions', child: DText(art.trim())),
                UserPostStrip(
                  label: 'Uploads',
                  noun: 'uploads',
                  count: stats?.postUploadCount,
                  query: client.posts.usePage(query: userStripQuery(uploads)),
                  onAll: () => open(uploads),
                ),
                if (hidden)
                  UserSection(
                    label: 'Favorites',
                    child: UserPrivateLine(
                      text:
                          '${user.name} keeps their favorites '
                          'private',
                    ),
                  )
                else
                  UserPostStrip(
                    label: 'Favorites',
                    noun: 'favorites',
                    count: stats?.favoriteCount,
                    query: client.posts.usePage(
                      query: userStripQuery(favorites),
                    ),
                    onAll: () => open(favorites),
                  ),
                if (user.stats != null) UserDetails(user: user),
              ],
            ),
          ),
        ],
      ),
    );
    return UserHistoryConnector(
      user: user,
      child: FilterControllerProvider<PostFilter, Post>(
        create: (_) => PostFilter(client),
        keys: (_) => [client],
        child: ghost
            ? page(false)
            : QueryBuilder(
                query: client.posts.usePage(query: userStripQuery(favorites)),
                builder: (context, favoriteState) =>
                    page(hidesFavorites(favoriteState.error)),
              ),
      ),
    );
  }
}

QueryMap userStripQuery(PostParams params) => {
  ...params.toQuery(),
  'limit': '${userStripTiles * 2}',
};

class UserSection extends StatelessWidget {
  const UserSection({
    super.key,
    required this.label,
    required this.child,
    this.count,
  });

  final String label;
  final int? count;
  final Widget child;

  @override
  Widget build(BuildContext context) => PostSectionBorder(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          PostSectionTitle(label: label, count: count),
          child,
        ],
      ),
    ),
  );
}

class UserPostStrip extends StatelessWidget {
  const UserPostStrip({
    super.key,
    required this.label,
    required this.noun,
    required this.count,
    required this.query,
    required this.onAll,
  });

  final String label;
  final String noun;
  final int? count;
  final InfiniteQuery<List<int>, int> query;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    if (isSkeleton(context)) {
      return UserSection(
        label: label,
        child: Row(
          spacing: 4,
          children: [
            for (int slot = 0; slot < userStripTiles; slot++)
              Expanded(
                child: PostThumbnail(id: -1 - slot, height: userStripHeight),
              ),
          ],
        ),
      );
    }
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: query,
      builder: (context, state) {
        final PostFilter? filter = context.watch<PostFilter?>();
        final List<int> shown = [
          for (final int id in state.data?.pages.firstOrNull ?? const [])
            if (client.posts.postCache.get(id) case final Post post
                when filter?.filter(post) ?? true)
              id,
        ].take(userStripTiles).toList();
        final bool loading = state.data == null && state.error == null;
        if (!loading && shown.isEmpty) return const SizedBox.shrink();
        final int? count = this.count;
        return UserSection(
          label: label,
          count: count,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Skeletonizer(
                enabled: loading,
                child: Row(
                  spacing: 4,
                  children: [
                    for (int slot = 0; slot < userStripTiles; slot++)
                      Expanded(
                        child: loading
                            ? PostThumbnail(
                                id: -1 - slot,
                                height: userStripHeight,
                              )
                            : slot < shown.length
                            ? PostThumbnail(
                                id: shown[slot],
                                height: userStripHeight,
                              )
                            : const SizedBox(),
                      ),
                  ],
                ),
              ),
              PostSectionLink(
                label: count == null
                    ? 'All $noun'
                    : 'All ${NumberFormat.decimalPattern().format(count)} '
                          '$noun',
                onTap: onAll,
              ),
            ],
          ),
        );
      },
    );
  }
}

class UserPrivateLine extends StatelessWidget {
  const UserPrivateLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Icon(Icons.lock, size: 18, color: dimTextColor(context)),
      Expanded(
        child: Text(text, style: TextStyle(color: dimTextColor(context))),
      ),
    ],
  );
}

class UserProfileActions extends StatelessWidget {
  const UserProfileActions({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    ValueNotifier<Traits> traits = context.watch<Client>().traits;
    String userTag = 'user:${user.id}';
    bool blocked = traits.value.denylist.contains(userTag);
    return PopupMenuButton<VoidCallback>(
      icon: const Icon(Icons.more_vert),
      onSelected: (value) => value(),
      itemBuilder: (context) => [
        PopupMenuTile(
          title: 'Browse',
          icon: Icons.open_in_browser,
          value: () async => launch(context.read<Client>().withHost(user.link)),
        ),
        PopupMenuTile(
          title: 'Report',
          icon: Icons.report,
          value: () => guardWithLogin(
            context: context,
            callback: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => UserReportScreen(user: user),
                ),
              );
            },
            error: 'You must be logged in to report users!',
          ),
        ),
        PopupMenuTile(
          title: blocked ? 'Unblock' : 'Block',
          icon: blocked ? Icons.check : Icons.block,
          value: () {
            if (blocked) {
              traits.value = traits.value.copyWith(
                denylist: traits.value.denylist.toList()..remove(userTag),
              );
            } else {
              traits.value = traits.value.copyWith(
                denylist: traits.value.denylist.toList()..add(userTag),
              );
            }
          },
        ),
      ],
    );
  }
}

class UserDetails extends StatelessWidget {
  const UserDetails({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    Widget info(
      IconData icon,
      String title,
      Object? value, {
      VoidCallback? onLongPress,
    }) {
      if (value == null) return const SizedBox();
      return UserInfoTile(
        icon: icon,
        title: title,
        value: value.toString(),
        onLongPress: onLongPress,
      );
    }

    return UserSection(
      label: 'Details',
      child: Column(
        children: [
          info(
            Icons.tag,
            'id',
            user.id.toString(),
            onLongPress: () {
              Clipboard.setData(ClipboardData(text: user.id.toString()));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 1),
                  content: Text('Copied user id #${user.id}'),
                ),
              );
            },
          ),
          if (user.stats case final stats?) ...[
            info(
              Icons.calendar_today,
              'joined',
              stats.createdAt != null
                  ? DateFormatting.named(stats.createdAt!)
                  : null,
            ),
            info(Icons.shield, 'rank', stats.levelString?.toLowerCase()),
            info(Icons.upload, 'posts', stats.postUploadCount),
            info(Icons.edit, 'edits', stats.postUpdateCount),
            info(Icons.favorite, 'favorites', stats.favoriteCount),
            info(Icons.comment, 'comments', stats.commentCount),
            info(Icons.forum, 'forum', stats.forumPostCount),
            if (stats.poolUpdateCount case final count? when count != 0)
              info(Icons.collections, 'pool edits', count),
            if (stats.artistUpdateCount case final count? when count != 0)
              info(Icons.brush, 'artist edits', count),
            if (stats.wikiUpdateCount case final count? when count != 0)
              info(Icons.menu_book, 'wiki edits', count),
            if (stats.noteUpdateCount case final count? when count != 0)
              info(Icons.sticky_note_2, 'note edits', count),
            info(Icons.trending_up, 'upload karma', stats.uploadKarma),
            info(
              Icons.hourglass_empty,
              'upload slots',
              stats.canUploadFree ? null : stats.uploadSlots,
            ),
            if ((
                  stats.positiveFeedbackCount ?? 0,
                  stats.neutralFeedbackCount ?? 0,
                  stats.negativeFeedbackCount ?? 0,
                )
                case (final positive, final neutral, final negative)
                when positive + neutral + negative > 0)
              info(
                Icons.thumbs_up_down,
                'feedback',
                '$positive positive, $neutral neutral, '
                    '$negative negative',
              ),
            if ([
                  if (stats.canApprovePosts) 'approve posts',
                  if (stats.canUploadFree) 'unrestricted uploads',
                ]
                case final permissions when permissions.isNotEmpty)
              info(Icons.verified_user, 'permissions', permissions.join(', ')),
            if ([
                  if (stats.isBanned) 'banned',
                  if (!stats.isVerified) 'unactivated',
                ]
                case final status when status.isNotEmpty)
              info(Icons.gavel, 'status', status.join(', ')),
          ],
        ],
      ),
    );
  }
}

class UserInfoTile extends StatelessWidget {
  const UserInfoTile({
    super.key,
    required this.value,
    required this.title,
    required this.icon,
    this.onLongPress,
  });

  final String value;
  final String title;
  final IconData icon;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: Theme.of(context).textTheme.bodySmall!.color,
    );
    final valueStyle = Theme.of(context).textTheme.titleMedium;

    return InkWell(
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: titleStyle),
                  Text(value, style: valueStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
