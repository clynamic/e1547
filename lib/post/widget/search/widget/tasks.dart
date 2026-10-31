import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/task/task.dart';
import 'package:flutter/material.dart';

/// Enqueues download tasks for [items]. The floating task bubble surfaces
/// progress; this call returns as soon as the tasks are persisted.
Future<void> postDownloadingNotification(
  BuildContext context,
  Set<Post> items,
) async {
  if (items.isEmpty) return;
  final TasksController controller = context.read<TasksController>();
  await controller.enqueueAll(
    items.map(
      (post) => TaskRequest(
        action: TaskAction.download,
        postId: post.id,
        metadata: TaskMetadata(
          previewUrl: post.preview,
          fileUrl: post.downloadUrl,
          fileName: post.downloadFileName,
          subject: postSubject(post),
        ),
      ),
    ),
  );
}

/// Enqueues favorite or unfavorite tasks for [items], skipping ones already in
/// the target state.
Future<void> postFavoritingNotification(
  BuildContext context,
  Set<Post> items,
  bool isLiked,
) async {
  if (items.isEmpty) return;
  final TasksController controller = context.read<TasksController>();
  final TaskAction action = isLiked
      ? TaskAction.unfavorite
      : TaskAction.favorite;
  final Iterable<Post> targets = items.where(
    (post) => isLiked ? post.isFavorited : !post.isFavorited,
  );
  if (targets.isEmpty) return;
  await controller.enqueueAll(
    targets.map(
      (post) => TaskRequest(
        action: action,
        postId: post.id,
        metadata: TaskMetadata(
          previewUrl: post.preview,
          subject: postSubject(post),
        ),
      ),
    ),
  );
}

String? postSubject(Post post) {
  final List<String> artists = filterArtists(post.tags['artist'] ?? const []);
  final String words = [
    ...(post.tags['character'] ?? const <String>[]).take(2),
    if (artists.isNotEmpty) 'by ${artists.first}',
  ].join(', ').replaceAll('_', ' ');
  return words.isEmpty ? null : words;
}
