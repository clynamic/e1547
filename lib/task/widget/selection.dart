import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';
import 'package:flutter/material.dart';

class TaskSelectionBar extends StatelessWidget {
  const TaskSelectionBar({
    super.key,
    required this.selection,
    required this.controller,
  });

  final SelectionLayoutData<Task> selection;
  final TasksController controller;

  Future<void> _apply(
    bool Function(TaskStatus status) applies,
    Future<void> Function(List<int> ids) action,
  ) async {
    final List<int> ids = selection.selections
        .where((task) => applies(task.status))
        .map((task) => task.id)
        .toList();
    selection.clear();
    await action(ids);
  }

  @override
  Widget build(BuildContext context) {
    final Set<Task> tasks = selection.selections;
    final bool active = tasks.any((task) => task.status.isActive);
    final bool retryable = tasks.any((task) => taskRetryable(task.status));
    final bool terminal = tasks.any((task) => task.status.isTerminal);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        spacing: 4,
        children: [
          IconButton(
            tooltip: 'Close',
            onPressed: selection.clear,
            icon: const Icon(Icons.close),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    countWords(tasks.length, 'task'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    taskSelectionWords(tasks),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: dimTextColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (active)
            DockAction(
              icon: Icons.block,
              label: 'Cancel',
              onTap: () => _apply(
                (status) => status.isActive,
                (ids) => Future.forEach(ids, controller.cancel),
              ),
            ),
          if (retryable)
            DockAction(
              icon: Icons.refresh,
              label: 'Retry',
              onTap: () => _apply(taskRetryable, controller.retryAll),
            ),
          if (terminal)
            DockAction(
              icon: Icons.clear_all,
              label: 'Remove',
              onTap: () => _apply(
                (status) => status.isTerminal,
                (ids) => Future.forEach(ids, controller.dismiss),
              ),
            ),
        ],
      ),
    );
  }
}

class DockAction extends StatelessWidget {
  const DockAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
    child: SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 1,
          children: [
            Icon(icon, size: 20),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    ),
  );
}
