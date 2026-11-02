import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    if (data == null) return;
    final directory = Directory(
      Platform.environment['PERF_OUT'] ?? 'scratch/perf-runs',
    );
    await directory.create(recursive: true);
    final label = Platform.environment['PERF_LABEL'] ?? 'run';

    final perf = data['perf'];
    if (perf != null) {
      await File('${directory.path}/$label.json')
          .writeAsString(const JsonEncoder.withIndent('  ').convert(perf));
    }

    for (final entry in data.entries) {
      if (!entry.key.startsWith('timeline_')) continue;
      final name = entry.key.substring('timeline_'.length);
      final timeline = Timeline.fromJson(entry.value as Map<String, dynamic>);
      final summary = TimelineSummary.summarize(timeline);
      await summary.writeTimelineToFile(
        '$label.$name',
        destinationDirectory: directory.path,
      );
    }
  },
);
