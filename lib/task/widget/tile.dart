import 'package:cached_network_image/cached_network_image.dart';
import 'package:e1547/app/app.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

bool taskRetryable(TaskStatus status) =>
    status == TaskStatus.failed || status == TaskStatus.canceled;

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.controller,
    required this.layoutData,
    this.ahead,
  });

  final Task task;
  final TasksController controller;
  final SelectionLayoutData<Task> layoutData;
  final int? ahead;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool selecting = layoutData.selections.isNotEmpty;
    final bool selected = layoutData.isSelected(task);
    final bool running = controller.isRunning(task.id);
    final ValueListenable<double?>? progress = running
        ? controller.progressOf(task.id)
        : null;
    Widget subtitle(double? value) => Text(
      taskSubtitle(task, ahead: ahead, progress: value),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 12, color: dimTextColor(context)),
    );
    return MouseCursorRegion(
      onSecondaryTap: () => layoutData.toggleSelection(task),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.08)
              : null,
          border: Border(top: BorderSide(color: AppStyle.of(context).line)),
        ),
        child: InkWell(
          onTap: selecting
              ? () => layoutData.toggleSelection(task)
              : const E621LinkParser().parseOnTap(
                  context,
                  PostLinking.getPostLink(task.postId),
                ),
          onLongPress: () => layoutData.toggleSelection(task),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                spacing: 14,
                children: [
                  TaskThumbnail(
                    task: task,
                    progress: progress,
                    selected: selected,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          taskTitle(task.action, task.status),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15),
                        ),
                        if (progress != null)
                          ValueListenableBuilder<double?>(
                            valueListenable: progress,
                            builder: (context, value, child) => subtitle(value),
                          )
                        else
                          subtitle(null),
                      ],
                    ),
                  ),
                  if (!selecting && taskRetryable(task.status))
                    TextButton(
                      onPressed: () => controller.retryAll([task.id]),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        foregroundColor: theme.colorScheme.onSurface,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      child: const Text('Retry'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

IconData taskActionIcon(TaskAction action) => switch (action) {
  TaskAction.download => Icons.download,
  TaskAction.favorite => Icons.favorite,
  TaskAction.unfavorite => Icons.heart_broken,
};

class TaskThumbnail extends StatelessWidget {
  const TaskThumbnail({
    super.key,
    required this.task,
    this.progress,
    this.selected = false,
  });

  final Task task;
  final ValueListenable<double?>? progress;
  final bool selected;

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String? previewUrl = task.metadata?.previewUrl;
    final Widget placeholder = Container(
      color: scheme.surfaceContainerHigh,
      alignment: Alignment.center,
      child: Icon(
        taskActionIcon(task.action),
        size: 20,
        color: scheme.onSurfaceVariant,
      ),
    );
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (previewUrl != null)
              CachedNetworkImage(
                imageUrl: previewUrl,
                cacheManager: context.read<BaseCacheManager>(),
                fit: BoxFit.cover,
                placeholder: (context, url) => placeholder,
                errorWidget: (context, url, error) => placeholder,
              )
            else
              placeholder,
            if (progress case final progress?)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ValueListenableBuilder<double?>(
                  valueListenable: progress,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value != null && value > 0 ? value : null,
                    minHeight: 3,
                    backgroundColor: Colors.black38,
                  ),
                ),
              ),
            if (selected)
              ColoredBox(
                color: scheme.primary.withValues(alpha: 0.85),
                child: Icon(Icons.check, color: scheme.onPrimary),
              ),
          ],
        ),
      ),
    );
  }
}
