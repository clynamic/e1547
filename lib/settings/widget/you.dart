import 'package:e1547/app/app.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';
import 'package:e1547/topic/topic.dart';
import 'package:e1547/traits/traits.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sub/flutter_sub.dart';
import 'package:intl/intl.dart';

String appThemeName(AppTheme theme) => switch (theme) {
  AppTheme.dark => 'Dark',
  AppTheme.amoled => 'AMOLED',
  AppTheme.light => 'Light',
  AppTheme.blue => 'Navy',
};

String appearanceWords({
  required AppTheme theme,
  required int tileSize,
  required Handedness hand,
}) =>
    '${appThemeName(theme)} · ${GridSize.nearest(tileSize).name} grid · '
    '${hand.name} hand';

String viewingWords({required bool upvote, required bool muted}) {
  final String words = [
    if (upvote) 'upvote on favorite',
    if (muted) 'videos start muted' else 'videos start with sound',
  ].join(' · ');
  return words[0].toUpperCase() + words.substring(1);
}

String privacyWords({
  required bool pin,
  required bool biometric,
  required bool? secure,
}) => [
  switch ((pin, biometric)) {
    (true, true) => 'PIN or fingerprint',
    (true, false) => 'PIN',
    (false, true) => 'Fingerprint',
    (false, false) => 'No PIN',
  },
  if (secure == true)
    'hidden from recent apps'
  else if (secure == false)
    'shows in recent apps',
].join(' · ');

String tasksWords({required int running, required int failed}) {
  if (running == 0 && failed == 0) return 'Nothing running';
  return [
    if (running > 0) '$running running',
    if (failed > 0) '$failed failed',
  ].join(' · ');
}

String advancedWords(int errorsToday) => [
  'Logs',
  'backup',
  if (errorsToday > 0) '${countWords(errorsToday, 'error')} today',
].join(' · ');

class YouPage extends StatelessWidget {
  const YouPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final String? username = client.identity.username;
    final String host = linkToDisplay(client.identity.host);
    if (username == null) {
      return Scaffold(
        body: LargeTitleScrollView(
          title: 'Guest',
          mark: const GuestMark(),
          subtitle: Text('Browsing $host'),
          actions: const [SwitchAccountButton(always: false)],
          slivers: [
            SliverBottomInsetPadding(
              sliver: SliverList.list(
                children: const [SignInCard(), YouRows(signedIn: false)],
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: QueryBuilder(
        query: client.users.useGetByName(name: username),
        builder: (context, user) => LargeTitleScrollView(
          title: username,
          mark: ValueListenableBuilder<Traits>(
            valueListenable: client.traits,
            builder: (context, traits, child) =>
                Avatar(traits.avatar, radius: largeTitleMarkSize / 2),
          ),
          subtitle: Text([?user.data?.stats?.levelString, host].join(' · ')),
          actions: const [SwitchAccountButton()],
          slivers: [
            SliverBottomInsetPadding(
              sliver: SliverList.list(
                children: [
                  YouCounts(username: username, stats: user.data?.stats),
                  const YouRows(signedIn: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GuestMark extends StatelessWidget {
  const GuestMark({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: wellColor(Theme.of(context)),
    ),
    child: Icon(
      Icons.person,
      size: 40,
      color: Theme.of(
        context,
      ).colorScheme.onSurface.withValues(alpha: lowTextOpacity),
    ),
  );
}

class SignInCard extends StatelessWidget {
  const SignInCard({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 16, top: 8, right: 16, bottom: 12),
    child: Material(
      color: wellColor(Theme.of(context)),
      borderRadius: BorderRadius.circular(AppStyle.of(context).largeRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppStyle.of(context).largeRadius),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => const IdentityPage())),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    const Text('Sign in', style: TextStyle(fontSize: 16)),
                    Text(
                      'To favorite, vote, comment and report',
                      style: TextStyle(
                        fontSize: 13,
                        color: dimTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: dimTextColor(context)),
            ],
          ),
        ),
      ),
    ),
  );
}

class YouCounts extends StatelessWidget {
  const YouCounts({super.key, required this.username, required this.stats});

  final String username;
  final UserStats? stats;

  @override
  Widget build(BuildContext context) {
    final NumberFormat format = NumberFormat.decimalPattern();
    void open(PostParams? params) => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            params == null ? const FavoritesPage() : PostsPage(params: params),
      ),
    );
    Widget count(String label, int? value, {VoidCallback? onTap}) => Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            spacing: 2,
            children: [
              SizedBox(
                height: 24,
                child: value == null
                    ? const SkeletonLine(fontSize: 18, widthFactor: 0.4)
                    : Text(
                        format.format(value),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: dimTextColor(context)),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 8, right: 8, bottom: 16),
      child: Row(
        children: [
          count('Favorites', stats?.favoriteCount, onTap: () => open(null)),
          count(
            'Uploads',
            stats?.postUploadCount,
            onTap: () => open(PostParams(tags: 'user:$username')),
          ),
          count('Comments', stats?.commentCount),
          count(
            'Forum',
            stats?.forumPostCount,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (context) => const TopicsPage())),
          ),
        ],
      ),
    );
  }
}

class YouRows extends StatelessWidget {
  const YouRows({super.key, required this.signedIn});

  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final Settings settings = context.watch<Settings>();
    final AppInfoClient? info = context.watch<AppInfoClient?>();
    void open(WidgetBuilder builder) =>
        Navigator.of(context).push(MaterialPageRoute(builder: builder));
    return ListenableBuilder(
      listenable: Listenable.merge([
        settings.theme,
        settings.tileSize,
        settings.handedness,
        settings.upvoteFavs,
        settings.muteVideos,
        settings.appPin,
        settings.biometricAuth,
        settings.secureDisplay,
      ]),
      builder: (context, child) => Column(
        children: [
          const YouTasksRow(),
          LinkRow(
            icon: Icons.palette,
            title: const Text('Appearance'),
            subtitle: appearanceWords(
              theme: settings.theme.value,
              tileSize: settings.tileSize.value,
              hand: settings.handedness.value,
            ),
            minHeight: 64,
            chevron: true,
            onTap: () => open((context) => const AppearanceSettingsPage()),
          ),
          LinkRow(
            icon: Icons.volume_up,
            title: const Text('Viewing and downloads'),
            subtitle: viewingWords(
              upvote: signedIn && settings.upvoteFavs.value,
              muted: settings.muteVideos.value,
            ),
            minHeight: 64,
            chevron: true,
            onTap: () => open((context) => const ViewingSettingsPage()),
          ),
          LinkRow(
            icon: Icons.lock,
            title: const Text('Privacy and security'),
            subtitle: privacyWords(
              pin: settings.appPin.value != null,
              biometric: settings.biometricAuth.value,
              secure: PlatformCapabilities.hasSecureDisplay
                  ? settings.secureDisplay.value
                  : null,
            ),
            minHeight: 64,
            chevron: true,
            onTap: () => open((context) => const SettingsPage()),
          ),
          LinkRow(
            icon: Icons.info,
            title: const Text('About e1547'),
            subtitle: info == null ? null : 'Version ${info.info.version}',
            trailing: info == null
                ? null
                : QueryBuilder(
                    query: info.useNewVersions(),
                    builder: (context, versions) =>
                        (versions.data?.isNotEmpty ?? false)
                        ? const PillBadge(label: 'Update')
                        : const SizedBox.shrink(),
                  ),
            minHeight: 64,
            chevron: true,
            onTap: () => open((context) => const AboutPage()),
          ),
          Builder(
            builder: (context) {
              final LogErrors? errors = context.watch<LogErrors?>();
              final DateTime now = DateTime.now();
              final int today =
                  errors?.errors
                      .where(
                        (e) =>
                            e.time.year == now.year &&
                            e.time.month == now.month &&
                            e.time.day == now.day,
                      )
                      .length ??
                  0;
              return LinkRow(
                icon: Icons.storage,
                title: const Text('Advanced'),
                subtitle: advancedWords(today),
                minHeight: 64,
                chevron: true,
                onTap: () => open((context) => const SettingsPage()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class YouTasksRow extends StatelessWidget {
  const YouTasksRow({super.key});

  @override
  Widget build(BuildContext context) {
    final TasksController? tasks = context.watch<TasksController?>();
    Widget row(int running, int failed) => LinkRow(
      icon: Icons.download,
      title: const Text('Tasks'),
      subtitle: tasksWords(running: running, failed: failed),
      minHeight: 64,
      chevron: true,
      below: running > 0 && tasks != null
          ? Padding(
              padding: const EdgeInsets.only(left: 56, right: 16, bottom: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).markRadius,
                ),
                child: ValueListenableBuilder<double>(
                  valueListenable: tasks.currentProgress,
                  builder: (context, value, child) => LinearProgressIndicator(
                    value: tasks.progress,
                    minHeight: 3,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.12),
                  ),
                ),
              ),
            )
          : null,
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (context) => const TasksPage())),
    );
    if (tasks == null) return row(0, 0);
    return SubStream<int>(
      create: () => tasks.repository
          .length(identity: tasks.identity, statuses: {TaskStatus.failed})
          .stream,
      keys: [tasks],
      builder: (context, failed) => row(tasks.active.length, failed.data ?? 0),
    );
  }
}
