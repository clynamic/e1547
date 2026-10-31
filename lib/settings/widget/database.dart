import 'dart:io';

import 'package:e1547/app/app.dart';
import 'package:e1547/app/widget/initialize.dart';
import 'package:e1547/logs/logs.dart';
import 'package:e1547/shared/shared.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

final _logger = Logger('DbManagement');

Future<void> exportDatabase(BuildContext context) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

  try {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.all(4),
              child: SizedBox(
                height: 28,
                width: 28,
                child: HexagonalLoadingIndicator(),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('Exporting database...'),
            ),
          ],
        ),
      ),
    );

    final dbPath = await getAppDatabasePath();
    final dbFile = File(dbPath);
    if (!dbFile.existsSync()) {
      throw Exception('Database file does not exist');
    }

    String? outputFile = await FilePicker.platform.saveFile(
      dialogTitle: 'Export Database',
      fileName: 'e1547_database_backup.db',
      type: FileType.custom,
      allowedExtensions: ['db'],
      bytes: await dbFile.readAsBytes(),
    );

    navigator.pop();
    if (outputFile != null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Database exported successfully')),
      );
    }
  } on Exception catch (e) {
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Export failed')));
    _logger.warn('Database export failed', null, e);
  }
}

Future<void> importDatabase(BuildContext context) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await _showImportWarning(context);
  if (!confirmed) return;

  try {
    // iOS needs custom file type declarations but we are lazy so we pick any
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Import Database',
      type: Platform.isIOS ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isIOS ? null : ['db'],
    );

    final path = result?.files.single.path;

    if (path == null) return;
    if (!context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.all(4),
              child: SizedBox(
                height: 28,
                width: 28,
                child: HexagonalLoadingIndicator(),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('Importing database...'),
            ),
          ],
        ),
      ),
    );

    try {
      await stageDbImport(path, '${await getAppDatabasePath()}.new');
    } on DatabaseImportException catch (e) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Invalid database file: ${e.inner}')),
      );
      _logger.warn('Database validation failed', null, e.inner);
      return;
    }

    navigator.pop();
    if (context.mounted) {
      await _showRestartDialog(context);
    }
  } on Exception catch (e) {
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text('Import failed: $e')));
  }
}

Future<bool> _showImportWarning(BuildContext context) => showDialog<bool>(
  context: context,
  builder: (context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: AlertDialog(
        title: const Text('Import Database'),
        content: const Text(
          'This will replace your current database. \n'
          'All data will be lost. This cannot be undone!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('IMPORT'),
          ),
        ],
      ),
    ),
  ),
).then((value) => value ?? false);

Future<void> _showRestartDialog(BuildContext context) => showDialog(
  context: context,
  barrierDismissible: false,
  builder: (context) => AlertDialog(
    title: const Text('Restart Required'),
    content: const Text('The app needs to restart to apply changes.'),
    actions: [
      TextButton(
        onPressed: () => AppInit.of(context).reinitialize(),
        child: const Text('RESTART NOW'),
      ),
    ],
  ),
);
