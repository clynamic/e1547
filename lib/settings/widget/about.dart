import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:e1547/app/app.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

const String appTagline = 'A sophisticated e621 browser';

const double aboutHeaderHeight = 340;

const List<HoneycombPatch> aboutPatches = [
  (center: Alignment(-0.64, -0.6), radius: 70, strength: 0.9),
  (center: Alignment(0.64, 0.24), radius: 90, strength: 0.8),
  (center: Alignment(0, -0.16), radius: 60, strength: 0.5),
  (center: Alignment(0.4, -0.84), radius: 40, strength: 0.6),
];

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  final ScrollController scroll = ScrollController();
  final RefreshNoteController note = RefreshNoteController();

  @override
  void dispose() {
    scroll.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppInfoClient? client = context.watch<AppInfoClient?>();
    final Query<List<AppVersion>>? versions = client?.useNewVersions();
    final Query<List<Donor>>? bundledDonors = client?.useBundledDonors();
    final Query<List<Donor>>? donors = client?.useDonors();
    final double top = MediaQuery.paddingOf(context).top;
    Future<void> refresh() async {
      final DateTime? since = versions?.state.timeCreated;
      final Object before = aboutSnapshot(versions?.state, donors?.state);
      await Future.wait([
        ?versions?.invalidate(),
        ?bundledDonors?.invalidate(),
        ?donors?.invalidate(),
      ]);
      if (!mounted) return;
      note.value = aboutRefreshNote(
        before: before,
        since: since,
        versions: versions?.state,
        donors: donors?.state,
      );
    }

    return ListenableProvider<RefreshNoteController>.value(
      value: note,
      child: Scaffold(
        body: RefreshShortcuts(
          onRefresh: refresh,
          child: Stack(
            children: [
              CustomScrollView(
                controller: scroll,
                physics: LargeTitleSnapPhysics(
                  range: () => aboutHeaderHeight - largeTitleBarHeight,
                  parent: refreshPhysics,
                ),
                slivers: [
                  SliverHexagonRefresh(
                    onRefresh: refresh,
                    header: SizedBox(
                      height: aboutHeaderHeight + top,
                      child: Parallax(
                        scroll: scroll,
                        child: const AboutBanner(),
                      ),
                    ),
                    headerExtent: aboutHeaderHeight + top,
                  ),
                  SliverBottomInsetPadding(
                    padding: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 16,
                    ),
                    sliver: SliverList.list(
                      children: [
                        if (PlatformCapabilities.isExperimental)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: AboutExperimental(),
                          ),
                        AboutVersion(newVersions: versions),
                        const SizedBox(height: 12),
                        const AboutLinks(),
                        const SizedBox(height: 16),
                        AboutDonations(
                          bundledDonors: bundledDonors,
                          donors: donors,
                        ),
                      ],
                    ),
                  ),
                  const SliverCollapseRoom(
                    range: aboutHeaderHeight - largeTitleBarHeight,
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: AboutBar(
                  scroll: scroll,
                  range: aboutHeaderHeight - largeTitleBarHeight,
                ),
              ),
              if (ModalRoute.of(context)?.impliesAppBarDismissal ?? false)
                AboutBack(scroll: scroll),
            ],
          ),
        ),
      ),
    );
  }
}

Object aboutSnapshot(
  QueryState<List<AppVersion>>? versions,
  QueryState<List<Donor>>? donors,
) => (
  versions: versions?.data?.map((e) => '${e.version}').join(','),
  donors: donors?.data == null ? null : Object.hashAll(donors!.data!),
);

RefreshNoteBuilder? aboutRefreshNote({
  required Object before,
  required DateTime? since,
  required QueryState<List<AppVersion>>? versions,
  required QueryState<List<Donor>>? donors,
}) {
  for (final QueryState<Object?>? state in [versions, donors]) {
    if (state case QueryError(:final error)) {
      return (context, retry) =>
          RefreshFailedNote(error: error, onRetry: retry, host: 'GitHub');
    }
  }
  if (since == null || aboutSnapshot(versions, donors) != before) return null;
  return (context, retry) => const RefreshNote('Up to date');
}

class AboutBar extends StatelessWidget {
  const AboutBar({super.key, required this.scroll, required this.range});

  final ScrollController scroll;
  final double range;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool back = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    return ListenableBuilder(
      listenable: scroll,
      builder: (context, child) {
        final double offset = scroll.hasClients ? scroll.offset : 0;
        final double shown = ((offset / range - 0.7) / 0.3).clamp(0, 1);
        return ColoredBox(
          color: theme.scaffoldBackgroundColor.withValues(alpha: shown),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: largeTitleBarHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  spacing: 4,
                  children: [
                    if (back) const SizedBox(width: 48),
                    Expanded(
                      child: Opacity(
                        opacity: shown,
                        child: Text(
                          'About ${AppInfo.instance.appName}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class AboutBack extends StatelessWidget {
  const AboutBack({super.key, required this.scroll});

  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final double top = MediaQuery.paddingOf(context).top;
    return ListenableBuilder(
      listenable: scroll,
      builder: (context, child) {
        final double offset = scroll.hasClients ? max(0, scroll.offset) : 0;
        return Positioned(
          left: 4,
          top: max(
            top + (largeTitleBarHeight - largeTitleFootHeight) / 2,
            top + aboutHeaderHeight - largeTitleFootHeight - offset,
          ),
          child: child!,
        );
      },
      child: const BackButton(),
    );
  }
}

class AboutBanner extends StatelessWidget {
  const AboutBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color background = theme.scaffoldBackgroundColor;
    return ColoredBox(
      color: Color.lerp(background, theme.colorScheme.onSurface, 0.024)!,
      child: Honeycomb(
        patches: aboutPatches,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [background.withValues(alpha: 0), background],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                top: 16 + MediaQuery.paddingOf(context).top,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  const DevOptionEnabler(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x99000000),
                            blurRadius: 30,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: AppIcon(radius: 56),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppInfo.instance.appName,
                    style: const TextStyle(fontSize: 26),
                  ),
                  Text(
                    appTagline,
                    style: TextStyle(
                      fontSize: 14,
                      color: dimTextColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutCard extends StatelessWidget {
  const AboutCard({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? AppStyle.of(context).well,
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class AboutMark extends StatelessWidget {
  const AboutMark({
    super.key,
    required this.icon,
    required this.tint,
    this.color,
    this.size = 36,
    this.radius = 10,
  });

  final IconData icon;
  final Color tint;
  final Color? color;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: tint,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: Icon(
      icon,
      size: 20,
      color:
          color ??
          Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: highTextOpacity),
    ),
  );
}

class DevOptionEnabler extends StatefulWidget {
  const DevOptionEnabler({super.key, required this.child});

  final Widget child;

  @override
  State<DevOptionEnabler> createState() => _DevOptionEnablerState();
}

class _DevOptionEnablerState extends State<DevOptionEnabler> {
  int taps = 0;
  Timer? reset;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final messenger = ScaffoldMessenger.of(context);
        reset?.cancel();
        setState(() => taps++);
        if (taps == 7) {
          messenger.clearSnackBars();
          messenger.showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 2),
              content: Text('You are now a developer!'),
            ),
          );
          context.read<Settings>().showDev.value = true;
          taps = 0;
        }
        reset = Timer(const Duration(seconds: 2), () {
          if (!mounted) return;
          setState(() => taps = 0);
        });
      },
      child: widget.child,
    );
  }
}

class AboutRow extends StatelessWidget {
  const AboutRow({
    super.key,
    required this.mark,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final Widget mark;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 16,
          children: [
            mark,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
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

class AboutExperimental extends StatelessWidget {
  const AboutExperimental({super.key});

  @override
  Widget build(BuildContext context) => AboutCard(
    child: AboutRow(
      mark: AboutMark(
        icon: Icons.warning_amber,
        tint: Theme.of(context).colorScheme.error.withValues(alpha: 0.18),
        color: Theme.of(context).colorScheme.error,
      ),
      title: 'Experimental platform',
      subtitle:
          'This platform is not supported. Expect bugs and missing '
          'features.',
    ),
  );
}

enum VersionState { looking, failed, newest, update }

VersionState versionStateOf(QueryState<List<AppVersion>>? state) {
  final List<AppVersion>? data = state?.data;
  if (data != null) {
    return data.isEmpty ? VersionState.newest : VersionState.update;
  }
  if (state?.isError ?? false) return VersionState.failed;
  return VersionState.looking;
}

class AboutVersion extends StatelessWidget {
  const AboutVersion({super.key, required this.newVersions});

  final Query<List<AppVersion>>? newVersions;

  @override
  Widget build(BuildContext context) {
    final String current = AppInfo.instance.version;
    final Color quiet = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.06);

    void openReleases() {
      final AppInfoClient? updater = context.read<AppInfoClient?>();
      if (updater == null) return;
      launch(updater.latestReleaseUrl());
    }

    Widget card(QueryState<List<AppVersion>>? state) {
      final VersionState version = versionStateOf(state);
      if (version == VersionState.update) {
        return AboutUpdateCard(
          current: current,
          versions: state!.data!,
          onUpdate: openReleases,
        );
      }
      return AboutCard(
        child: AboutRow(
          mark: switch (version) {
            VersionState.newest => const AboutMark(
              icon: Icons.check,
              tint: Color(0x2E81C784),
            ),
            VersionState.failed => AboutMark(
              icon: Icons.error_outline,
              tint: quiet,
            ),
            _ => AboutMark(icon: Icons.update, tint: quiet),
          },
          title: 'Version $current',
          subtitle: switch (version) {
            VersionState.newest => 'The newest there is',
            VersionState.failed => 'Could not look for updates',
            _ => 'Looking for updates',
          },
          onTap: version == VersionState.failed ? openReleases : null,
        ),
      );
    }

    final Query<List<AppVersion>>? query = newVersions;
    if (query == null) return card(null);
    return QueryBuilder(query: query, builder: (context, state) => card(state));
  }
}

class AboutUpdateCard extends StatelessWidget {
  const AboutUpdateCard({
    super.key,
    required this.current,
    required this.versions,
    required this.onUpdate,
  });

  final String current;
  final List<AppVersion> versions;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return AboutCard(
      color: accent.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Row(
              spacing: 14,
              children: [
                AboutMark(
                  icon: Icons.upload,
                  tint: accent.withValues(alpha: 0.18),
                  color: accent,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${versions.first.version} is out',
                        style: const TextStyle(fontSize: 16),
                      ),
                      Text(
                        'You have $current',
                        style: TextStyle(
                          fontSize: 13,
                          color: dimTextColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: onUpdate,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Text('Update'),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) =>
                      AboutChanges(versions: versions, onUpdate: onUpdate),
                ),
                style: TextButton.styleFrom(
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [Text('What is new'), Icon(Icons.chevron_right)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutChanges extends StatelessWidget {
  const AboutChanges({
    super.key,
    required this.versions,
    required this.onUpdate,
  });

  final List<AppVersion> versions;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('What is new'),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 400),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final AppVersion release in versions) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  [?release.name, '${release.version}'].join(' · '),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ?switch (release.description) {
                final String description => Text(description),
                null => null,
              },
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: Navigator.of(context).maybePop,
        child: const Text('Later'),
      ),
      TextButton(onPressed: onUpdate, child: const Text('Update')),
    ],
  );
}

typedef AboutLink = ({
  IconData icon,
  Color? tint,
  String title,
  String subtitle,
  VoidCallback onTap,
});

class AboutLinks extends StatelessWidget {
  const AboutLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final AppInfo info = AppInfo.instance;
    final bool fromStore = [
      Source.IS_INSTALLED_FROM_PLAY_STORE,
      Source.IS_INSTALLED_FROM_APP_STORE,
    ].contains(info.source);
    final List<AboutLink> links = [
      if (info.github case final github?)
        (
          icon: Icons.code,
          tint: null,
          title: 'Source code',
          subtitle: 'GitHub',
          onTap: () => launch('https://github.com/$github'),
        ),
      if (info.discord case final discord?)
        (
          icon: Icons.chat,
          tint: const Color(0x407986CB),
          title: 'Chat with us',
          subtitle: 'Discord',
          onTap: () => launch('https://discord.gg/$discord'),
        ),
      if (info.forumTopicId case final topic?)
        (
          icon: Icons.forum,
          tint: const Color(0x99012E57),
          title: 'Forum thread',
          subtitle: 'On e621',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => TopicLoadingPage(topic)),
          ),
        ),
      if (info.website case final website?)
        (
          icon: Icons.home,
          tint: null,
          title: 'Website',
          subtitle: website,
          onTap: () => launch('https://$website'),
        ),
      if (info.kofi case final kofi? when !fromStore)
        (
          icon: Icons.local_cafe,
          tint: const Color(0x40FF5E5B),
          title: 'Support the app',
          subtitle: 'Ko-fi',
          onTap: () => launch('https://ko-fi.com/$kofi'),
        ),
      if (info.email case final email?)
        (
          icon: Icons.email,
          tint: null,
          title: 'Write to us',
          subtitle: 'Email',
          onTap: () => launch('mailto:$email'),
        ),
      (
        icon: Icons.store,
        tint: null,
        title: 'Rate it',
        subtitle: 'Play Store',
        onTap: () => launch(
          Platform.isAndroid
              ? 'https://play.google.com/store/apps/details?id=${info.packageName}'
              : 'https://play.google.com/store/search?q=${info.packageName}',
        ),
      ),
    ];
    return Column(
      spacing: 8,
      children: [
        for (int i = 0; i < links.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Expanded(child: AboutTile(link: links[i])),
                Expanded(
                  child: i + 1 < links.length
                      ? AboutTile(link: links[i + 1])
                      : const SizedBox(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class AboutTile extends StatelessWidget {
  const AboutTile({super.key, required this.link});

  final AboutLink link;

  @override
  Widget build(BuildContext context) => AboutCard(
    child: InkWell(
      onTap: link.onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            AboutMark(
              icon: link.icon,
              tint:
                  link.tint ??
                  Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.08),
              size: 40,
              radius: 12,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(link.title, style: const TextStyle(fontSize: 15)),
                Text(
                  link.subtitle,
                  style: TextStyle(fontSize: 12, color: dimTextColor(context)),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Widget donorsSection(
  QueryState<List<Donor>>? assetDonations,
  QueryState<List<Donor>>? githubDonations,
) {
  final List<Donor>? list = githubDonations?.data ?? assetDonations?.data;
  final bool failed =
      (githubDonations?.isError ?? false) && (assetDonations?.isError ?? false);
  if (failed || (list?.isEmpty ?? false)) return const SizedBox();
  return AboutDonorsCard(donors: list);
}

class AboutDonations extends StatelessWidget {
  const AboutDonations({super.key, this.bundledDonors, this.donors});

  final Query<List<Donor>>? bundledDonors;
  final Query<List<Donor>>? donors;

  @override
  Widget build(BuildContext context) {
    final Query<List<Donor>>? bundled = bundledDonors;
    final Query<List<Donor>>? remote = donors;
    if (bundled == null || remote == null) return const SizedBox();
    return QueryBuilder(
      query: bundled,
      builder: (context, assetDonations) => QueryBuilder(
        query: remote,
        builder: (context, githubDonations) =>
            donorsSection(assetDonations, githubDonations),
      ),
    );
  }
}

class AboutDonorsCard extends StatelessWidget {
  const AboutDonorsCard({super.key, required this.donors});

  final List<Donor>? donors;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? email = AppInfo.instance.email;
    final String? username = context
        .watch<IdentityClient?>()
        ?.identity
        .username;
    final List<Donor>? list = donors;
    return AboutCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              spacing: 14,
              children: [
                const Icon(Icons.favorite, color: Colors.pinkAccent),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Donors', style: TextStyle(fontSize: 18)),
                      Text(
                        'They keep ${AppInfo.instance.appName} going. '
                        'Thank you.',
                        style: TextStyle(
                          fontSize: 13,
                          color: dimTextColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final Donor donor
              in list?.sortByDonation() ??
                  [for (int i = 0; i < 3; i++) DonorGhost(i)])
            Skeletonizer(
              enabled: list == null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 14,
                  children: [
                    DonorAvatar(donor: donor),
                    Expanded(
                      child: Text(
                        donor.name,
                        style: TextStyle(
                          fontSize: 15,
                          color:
                              username != null &&
                                  donor.handles['e621'] == username
                              ? theme.colorScheme.primary
                              : null,
                        ),
                      ),
                    ),
                    Text(
                      donor.formattedAmounts(),
                      style: TextStyle(
                        fontSize: 14,
                        color: dimTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (email != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => launch('mailto:$email'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Text('Not on the list? Write to us'),
                      Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class AboutUpdateIcon extends StatelessWidget {
  const AboutUpdateIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final query = context.watch<AppInfoClient?>()?.useNewVersions();
    if (query == null) return const Icon(Icons.info);
    return QueryBuilder(
      query: query,
      builder: (context, state) {
        if (state.data?.isNotEmpty ?? false) {
          return Stack(
            children: [
              const Icon(Icons.update),
              Positioned(
                bottom: 0,
                left: 0,
                child: Container(
                  height: 10,
                  width: 10,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          );
        } else {
          return const Icon(Icons.info);
        }
      },
    );
  }
}
