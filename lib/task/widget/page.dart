import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sub/flutter_sub.dart';

Future<void> cancelAllTasks(
  BuildContext context,
  TasksController controller,
  List<Task> tasks,
) async {
  final List<int> ids = [
    for (final Task task
        in tasks.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt)))
      if (task.status.isActive) task.id,
  ];
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  await controller.cancelAll();
  messenger.showSnackBar(
    SnackBar(
      content: Text('${countWords(ids.length, 'task')} canceled'),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => controller.retryAll(ids),
      ),
    ),
  );
}

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final TasksController controller = context.read<TasksController>();
    return TasksListProvider(
      child: Consumer<TasksListController>(
        builder: (context, listController, _) {
          final List<Task> items = listController.items ?? const [];
          return _SuppressBubbleWhileMounted(
            controller: controller,
            child: SelectionLayout<Task>(
              items: items,
              keyOf: (task) => task.id,
              child: Builder(
                builder: (context) {
                  final SelectionLayoutData<Task> selection =
                      SelectionLayout.of<Task>(context);
                  final bool selecting = selection.selections.isNotEmpty;
                  int count(TaskGroup group) => items
                      .where((task) => taskGroupOf(task.status) == group)
                      .length;
                  final bool active = count(TaskGroup.running) > 0;
                  final bool done =
                      count(TaskGroup.done) + count(TaskGroup.canceled) > 0;
                  return NavBarDock(
                    full: selecting,
                    builder: selecting
                        ? (_) => TaskSelectionBar(
                            selection: selection,
                            controller: controller,
                          )
                        : null,
                    child: Scaffold(
                      body: LargeTitleScrollView(
                        title: 'Tasks',
                        subtitle: Text(
                          selecting
                              ? '${selection.selections.length} selected'
                              : tasksWords(
                                  running: count(TaskGroup.running),
                                  failed: count(TaskGroup.failed),
                                  canceled: count(TaskGroup.canceled),
                                ),
                        ),
                        actions: [
                          if (!selecting && active)
                            _TitleAction(
                              label: 'Cancel all',
                              onPressed: () =>
                                  cancelAllTasks(context, controller, items),
                            ),
                          if (!selecting && done)
                            _TitleAction(
                              label: 'Clear done',
                              onPressed: controller.clearDone,
                            ),
                        ],
                        slivers: const [
                          SliverBottomInsetPadding(sliver: SliverTasksList()),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TitleAction extends StatelessWidget {
  const _TitleAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    child: Text(label),
  );
}

class _SuppressBubbleWhileMounted extends StatelessWidget {
  const _SuppressBubbleWhileMounted({
    required this.controller,
    required this.child,
  });

  final TasksController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SubEffect(
      effect: () {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => controller.suppressBubble.value = true,
        );
        return () => WidgetsBinding.instance.addPostFrameCallback(
          (_) => controller.suppressBubble.value = false,
        );
      },
      keys: [controller],
      child: child,
    );
  }
}
