import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';
import 'package:flutter/material.dart';

int _itemComparator(Task a, Task b) {
  if (a.status.isActive) {
    final int byTime = a.createdAt.compareTo(b.createdAt);
    if (byTime != 0) return byTime;
    return a.id.compareTo(b.id);
  }
  final int byTime = b.createdAt.compareTo(a.createdAt);
  if (byTime != 0) return byTime;
  return b.id.compareTo(a.id);
}

Map<int, int> tasksAhead(Iterable<Task> tasks) {
  final List<Task> pending =
      tasks.where((task) => task.status == TaskStatus.pending).toList()
        ..sort(_itemComparator);
  return {for (int i = 0; i < pending.length; i++) pending[i].id: i};
}

class TasksListView extends StatelessWidget {
  const TasksListView({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomScrollView(slivers: [SliverTasksList()]);
}

class SliverTasksList extends StatelessWidget {
  const SliverTasksList({super.key});

  @override
  Widget build(BuildContext context) {
    final TasksListController controller = context.watch<TasksListController>();
    final SelectionLayoutData<Task> layoutData = SelectionLayout.of<Task>(
      context,
    );
    final Map<int, int> ahead = tasksAhead(controller.items ?? const []);
    return PagedSliverGroupedListView<int, Task, TaskGroup>(
      state: controller.state,
      fetchNextPage: () {},
      groupBy: (task) => taskGroupOf(task.status),
      groupComparator: (a, b) => a.index.compareTo(b.index),
      itemComparator: _itemComparator,
      groupSeparatorBuilder: (value) => SectionLabel(taskGroupLabel(value)),
      builderDelegate: defaultPagedChildBuilderDelegate<Task>(
        onRetry: () {},
        onEmpty: const Text('No tasks'),
        onError: const Text('Failed to load tasks'),
        itemBuilder: (context, task, index) => TaskTile(
          task: task,
          controller: context.read<TasksController>(),
          layoutData: layoutData,
          ahead: ahead[task.id],
        ),
      ),
    );
  }
}
