import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';

String tasksWords({
  required int running,
  required int failed,
  int canceled = 0,
}) {
  if (running == 0 && failed == 0 && canceled == 0) return 'Nothing running';
  return [
    if (running > 0) '$running running',
    if (failed > 0) '$failed failed',
    if (canceled > 0) '$canceled canceled',
  ].join(' · ');
}

String taskTitle(TaskAction action, TaskStatus status) {
  final String noun = switch (action) {
    TaskAction.download => 'download',
    TaskAction.favorite => 'favorite',
    TaskAction.unfavorite => 'unfavorite',
  };
  final String word = switch (status) {
    TaskStatus.pending => 'Waiting to $noun',
    TaskStatus.running => switch (action) {
      TaskAction.download => 'Downloading',
      TaskAction.favorite => 'Favoriting',
      TaskAction.unfavorite => 'Unfavoriting',
    },
    TaskStatus.completed => switch (action) {
      TaskAction.download => 'Downloaded',
      TaskAction.favorite => 'Favorited',
      TaskAction.unfavorite => 'Unfavorited',
    },
    TaskStatus.failed => '$noun failed',
    TaskStatus.canceled => '$noun canceled',
  };
  return word[0].toUpperCase() + word.substring(1);
}

const List<String> _ordinals = [
  'Third',
  'Fourth',
  'Fifth',
  'Sixth',
  'Seventh',
  'Eighth',
  'Ninth',
  'Tenth',
];

String queueWords(int ahead) {
  if (ahead == 0) return 'Next in line';
  final int place = ahead + 2;
  if (place - 3 < _ordinals.length) return '${_ordinals[place - 3]} in line';
  final String suffix = switch (place % 100) {
    11 || 12 || 13 => 'th',
    _ => switch (place % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    },
  };
  return '$place$suffix in line';
}

String taskSubject(Task task) =>
    task.metadata?.subject ?? 'Post #${task.postId}';

String taskSubtitle(
  Task task, {
  int? ahead,
  double? progress,
  DateTime? now,
}) => switch (task.status) {
  TaskStatus.pending => queueWords(ahead ?? 0),
  TaskStatus.running =>
    progress == null || progress <= 0
        ? taskSubject(task)
        : '${taskSubject(task)} · ${(progress * 100).round()}%',
  TaskStatus.failed => task.error ?? 'Something went wrong',
  TaskStatus.completed || TaskStatus.canceled =>
    '${taskSubject(task)} · '
        '${DateFormatting.age(task.completedAt ?? task.createdAt, now: now)}',
};

enum TaskGroup { done, failed, canceled, running }

TaskGroup taskGroupOf(TaskStatus status) => switch (status) {
  TaskStatus.completed => TaskGroup.done,
  TaskStatus.failed => TaskGroup.failed,
  TaskStatus.canceled => TaskGroup.canceled,
  TaskStatus.pending || TaskStatus.running => TaskGroup.running,
};

String taskGroupLabel(TaskGroup group) => switch (group) {
  TaskGroup.done => 'Done',
  TaskGroup.failed => 'Failed',
  TaskGroup.canceled => 'Canceled',
  TaskGroup.running => 'Running',
};

String taskSelectionWords(Iterable<Task> tasks) {
  final Map<TaskGroup, int> counts = {};
  for (final Task task in tasks) {
    counts.update(
      taskGroupOf(task.status),
      (value) => value + 1,
      ifAbsent: () => 1,
    );
  }
  if (counts.length == 1) return taskGroupLabel(counts.keys.single);
  return [
    for (final TaskGroup group in const [
      TaskGroup.running,
      TaskGroup.failed,
      TaskGroup.canceled,
      TaskGroup.done,
    ])
      if (counts[group] case final count?)
        '$count ${taskGroupLabel(group).toLowerCase()}',
  ].join(' · ');
}
