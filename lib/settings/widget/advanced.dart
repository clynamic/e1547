import 'package:e1547/app/app.dart';
import 'package:e1547/files/files.dart';
import 'package:e1547/logs/logs.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:filesize/filesize.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_sub/flutter_sub.dart';

int errorsOn(DateTime day, LogErrors? errors) =>
    errors?.errors
        .where(
          (e) =>
              e.time.year == day.year &&
              e.time.month == day.month &&
              e.time.day == day.day,
        )
        .length ??
    0;

String errorsTodayWords(int count) =>
    count == 0 ? 'No errors today' : '${countWords(count, 'error')} today';

class AdvancedSettingsPage extends StatelessWidget {
  const AdvancedSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Settings settings = context.watch<Settings>();
    final bool logs = context.watch<Logs?>() != null;
    final String today = errorsTodayWords(
      errorsOn(DateTime.now(), context.watch<LogErrors?>()),
    );
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([
          settings.showDev,
          settings.showBeta,
          settings.verboseLogs,
        ]),
        builder: (context, child) => LargeTitleScrollView(
          title: 'Advanced',
          subtitle: logs ? Text(today) : null,
          slivers: [
            SliverBottomInsetPadding(
              sliver: SliverList.list(
                children: [
                  if (logs)
                    LinkRow(
                      title: const Text('Logs'),
                      subtitle: today,
                      chevron: true,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const LogsPage(),
                        ),
                      ),
                    ),
                  const SettingsLabel('Your data'),
                  LinkRow(
                    title: const Text('Back up'),
                    subtitle:
                        'Saves follows, saved searches and history to a file',
                    chevron: true,
                    onTap: () => exportDatabase(context),
                  ),
                  LinkRow(
                    title: const Text('Restore from a backup'),
                    chevron: true,
                    onTap: () => importDatabase(context),
                  ),
                  const SettingsLabel('Space'),
                  const ImageCacheRow(),
                  if (settings.showDev.value) ...[
                    const SettingsLabel('Developer'),
                    SwitchRow(
                      title: 'Developer mode',
                      subtitle: 'On since seven taps on the mark in About',
                      value: settings.showDev.value,
                      onChanged: (value) => settings.showDev.value = value,
                    ),
                    SwitchRow(
                      title: 'Beta features',
                      subtitle: 'Try features still in the works',
                      value: settings.showBeta.value,
                      onChanged: (value) => settings.showBeta.value = value,
                    ),
                    SwitchRow(
                      title: 'Verbose logs',
                      subtitle: 'Logs every request and answer',
                      value: settings.verboseLogs.value,
                      onChanged: (value) => settings.verboseLogs.value = value,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ImageCacheRow extends StatelessWidget {
  const ImageCacheRow({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStorage storage = context.watch<AppStorage>();
    return SubStream<int>(
      create: () => FileCacheRepository(
        database: storage.sqlite,
      ).totalLength(fileCacheKey),
      keys: [storage],
      builder: (context, size) => LinkRow(
        title: const Text('Image cache'),
        loading: !size.hasData,
        subtitle: size.data == null
            ? null
            : '${filesize(size.data!, 0)} on this device',
        trailing: (size.data ?? 0) == 0
            ? null
            : TextButton(
                onPressed: () => context.read<BaseCacheManager>().emptyCache(),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: const Text('Clear'),
              ),
      ),
    );
  }
}
