import 'dart:async';

import 'package:dio/dio.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/logs/logs.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

String taskFailureWords(Object error) => switch (error) {
  DioException(response: null) => 'The site did not answer',
  DioException() => 'The site answered with an error',
  FileDownloadException() => 'The file could not be saved',
  _ => 'Something went wrong',
};

enum TaskKind { none, download, favorite, unfavorite, mixed, done }

const Duration _lingerAfterDone = Duration(seconds: 2);

class TasksController extends ChangeNotifier {
  TasksController({
    required this.repository,
    required this.client,
    required this.cacheManager,
    required this.settings,
    required this.identity,
  }) {
    _init();
  }

  final TaskRepository repository;
  final Client client;
  final BaseCacheManager cacheManager;
  final Settings settings;
  final int identity;

  late final Logger _logger = Logger('TasksController', {'identity': identity});

  List<Task> _active = const [];
  List<Task> get active => _active;

  int _runningTotal = 0;
  int _runningDone = 0;
  int get runningTotal => _runningTotal;
  int get runningDone => _runningDone;

  final Set<int> _runningIds = {};
  bool isRunning(int taskId) => _runningIds.contains(taskId);

  final Set<int> _canceledIds = {};

  /// Sum of in-flight progress across all running tasks (0..n), driving the
  /// aggregate bubble progress.
  final ValueNotifier<double> currentProgress = ValueNotifier(0);

  /// Per-task download progress, so each running tile updates on its own
  /// without rebuilding the others.
  final Map<int, ValueNotifier<double?>> _progress = {};
  ValueListenable<double?>? progressOf(int taskId) => _progress[taskId];

  StreamSubscription<List<Task>>? _activeSub;
  Timer? _hideTimer;
  bool _seeded = false;
  int _downloadWorkers = 0;
  bool _drainingApi = false;
  bool _disposed = false;

  // Downloads hit the CDN, which is free of the API rate limit, so they run
  // concurrently. Favorites and unfavorites stay on a single sequential lane.
  static const int _maxConcurrentDownloads = 4;

  // Kept separate from the controller's own listeners so toggling doesn't
  // mark Provider scopes dirty mid-build.
  final ValueNotifier<bool> suppressBubble = ValueNotifier<bool>(false);

  TaskKind get kind {
    if (_active.isEmpty) {
      return _runningTotal > 0 ? TaskKind.done : TaskKind.none;
    }
    final actions = _active.map((e) => e.action).toSet();
    if (actions.length > 1) return TaskKind.mixed;
    return switch (actions.first) {
      TaskAction.download => TaskKind.download,
      TaskAction.favorite => TaskKind.favorite,
      TaskAction.unfavorite => TaskKind.unfavorite,
    };
  }

  double get progress {
    if (_runningTotal == 0) return 0;
    return ((_runningDone + currentProgress.value) / _runningTotal).clamp(0, 1);
  }

  void _recomputeProgress() {
    double inFlight = 0;
    for (final notifier in _progress.values) {
      inFlight += notifier.value ?? 1;
    }
    currentProgress.value = inFlight;
  }

  Future<void> _init() async {
    await repository.resetRunning(identity: identity);
    _activeSub = repository.active(identity: identity).stream.listen((list) {
      final bool wasActive = _active.isNotEmpty;
      _active = list;
      if (!_seeded) {
        _seeded = true;
        if (list.isNotEmpty) {
          _runningTotal = list.length;
          _runningDone = 0;
        }
      }
      if (list.isNotEmpty) {
        _hideTimer?.cancel();
        _hideTimer = null;
      } else if (wasActive) {
        _hideTimer?.cancel();
        _hideTimer = Timer(_lingerAfterDone, _resetCounters);
      }
      notifyListeners();
    });
    unawaited(_runSweep());
    _kick();
  }

  void _resetCounters() {
    _runningTotal = 0;
    _runningDone = 0;
    notifyListeners();
  }

  Future<void> _runSweep() async {
    try {
      await repository.sweep(
        action: TaskAction.download,
        status: TaskStatus.completed,
        maxAge: const Duration(days: 7),
      );
      for (final action in const [TaskAction.favorite, TaskAction.unfavorite]) {
        await repository.sweep(
          action: action,
          status: TaskStatus.completed,
          maxAge: const Duration(days: 1),
        );
      }
      for (final action in TaskAction.values) {
        for (final status in const [TaskStatus.failed, TaskStatus.canceled]) {
          await repository.sweep(
            action: action,
            status: status,
            maxAge: const Duration(days: 1),
          );
        }
      }
    } on Object catch (e, s) {
      _logger.warn('Task sweep failed', null, e, s);
    }
  }

  Future<List<Task>> enqueueAll(Iterable<TaskRequest> requests) async {
    final List<TaskRequest> list = requests.toList();
    if (list.isEmpty) return const [];
    if (!await _prepareDownloads(list.map((e) => e.action))) {
      return const [];
    }
    return _add(list);
  }

  Future<List<Task>> _add(
    List<TaskRequest> list, {
    Iterable<int> replacing = const [],
  }) async {
    _hideTimer?.cancel();
    _hideTimer = null;
    final List<Task> created = await repository.transaction(() async {
      for (final int id in replacing) {
        await repository.remove(id);
      }
      final Map<TaskLane, TaskAction> queued = await repository.queuedActions(
        identity: identity,
      );
      final List<TaskRequest> fresh = [];
      for (final request in list) {
        final TaskLane lane = request.action.laneOf(request.postId);
        if (queued[lane] == request.action) continue;
        queued[lane] = request.action;
        fresh.add(request);
      }
      return repository.addAll(fresh, identity);
    });
    _runningTotal += created.length;
    notifyListeners();
    _kick();
    return created;
  }

  Future<bool> _prepareDownloads(Iterable<TaskAction> actions) async =>
      !actions.contains(TaskAction.download) ||
      await FileDownloader.prepareDirectory(
        directory: settings.downloadPath.value,
        onDirectoryChanged: (p) => settings.downloadPath.value = p,
      );

  void _kick() {
    _drainDownloads();
    unawaited(_drainApi());
  }

  void _drainDownloads() {
    while (!_disposed && _downloadWorkers < _maxConcurrentDownloads) {
      _downloadWorkers++;
      unawaited(_downloadWorker().whenComplete(() => _downloadWorkers--));
    }
  }

  Future<void> _downloadWorker() async {
    while (!_disposed) {
      final Task? next = await repository.claimNext(
        identity: identity,
        actions: const {TaskAction.download},
      );
      if (next == null) break;
      await _process(next);
    }
  }

  Future<void> _drainApi() async {
    if (_drainingApi || _disposed) return;
    _drainingApi = true;
    try {
      while (!_disposed) {
        final Task? next = await repository.claimNext(
          identity: identity,
          actions: const {TaskAction.favorite, TaskAction.unfavorite},
        );
        if (next == null) break;
        await _process(next);
      }
    } finally {
      _drainingApi = false;
    }
  }

  Future<void> _process(Task task) async {
    _runningIds.add(task.id);
    _progress[task.id] = ValueNotifier<double?>(0);
    notifyListeners();
    try {
      await _runOne(task);
      if (_disposed) return;
      final TaskStatus? current = await repository.readStatus(task.id);
      if (current == TaskStatus.running) {
        await repository.markCompleted(task.id);
      }
    } on Object catch (e, s) {
      _logger.warn(
        'Task {task} ({action}) failed',
        {'task': task.id, 'action': task.action.name},
        e,
        s,
      );
      if (_disposed) return;
      final TaskStatus? current = await repository.readStatus(task.id);
      if (current == TaskStatus.running) {
        await repository.markFailed(task.id, taskFailureWords(e));
      }
    } finally {
      _runningIds.remove(task.id);
      _canceledIds.remove(task.id);
      if (!_disposed) {
        _runningDone++;
        _progress.remove(task.id)?.dispose();
        _recomputeProgress();
        notifyListeners();
      }
    }
  }

  Future<void> _runOne(Task task) async {
    switch (task.action) {
      case TaskAction.download:
        await _runDownload(task);
      case TaskAction.favorite:
        if (await client.posts.useAddFavorite().mutate(task.postId)
            case MutationError(:final error, :final stackTrace)) {
          Error.throwWithStackTrace(error, stackTrace);
        }
        if (settings.upvoteFavs.value) {
          // upvote is best-effort once the favorite succeeded
          if (await client.posts.useVote(id: task.postId).mutate((
                upvote: true,
                replace: true,
              ))
              case MutationError(:final error, :final stackTrace)) {
            _logger.warn(
              'Upvote after favorite failed for post {post}',
              {'post': task.postId},
              error,
              stackTrace,
            );
          }
        }
      case TaskAction.unfavorite:
        if (await client.posts.useRemoveFavorite().mutate(task.postId)
            case MutationError(:final error, :final stackTrace)) {
          Error.throwWithStackTrace(error, stackTrace);
        }
    }
  }

  Future<void> _runDownload(Task task) async {
    final String? url = task.metadata?.fileUrl;
    final String? fileName = task.metadata?.fileName;
    if (url == null || fileName == null) {
      throw FileDownloadException(
        'Download task missing file metadata (post #${task.postId})',
      );
    }
    final ValueNotifier<double?>? progress = _progress[task.id];
    await for (final response in cacheManager.getFileStream(
      url,
      withProgress: true,
    )) {
      if (_canceledIds.contains(task.id)) return;
      if (response is DownloadProgress) {
        progress?.value = (response.progress ?? 0).clamp(0, 1);
        _recomputeProgress();
      } else if (response is FileInfo) {
        if (await repository.readStatus(task.id) != TaskStatus.running ||
            _canceledIds.contains(task.id)) {
          return;
        }
        progress?.value = null;
        _recomputeProgress();
        try {
          await FileDownloader.downloadImage(
            file: response.file,
            directory: settings.downloadPath.value,
            folderName: AppInfo.instance.appName,
            fileName: fileName,
            onDirectoryChanged: (p) => settings.downloadPath.value = p,
          );
        } on FileDownloadException {
          rethrow;
        } on Exception catch (e) {
          throw FileDownloadException.from(e);
        }
        return;
      }
    }
    throw FileDownloadException('Download stream ended without file');
  }

  Future<void> cancel(int taskId) {
    if (isRunning(taskId)) _canceledIds.add(taskId);
    return repository.markCanceled(taskId);
  }

  Future<void> dismiss(int taskId) => repository.remove(taskId);

  Future<void> retryAll(Iterable<int> taskIds) async {
    final List<Task> retried = [
      for (final id in taskIds) await repository.get(id),
    ];
    if (!await _prepareDownloads(retried.map((e) => e.action))) return;
    await _add([
      for (final task in retried)
        TaskRequest(
          action: task.action,
          postId: task.postId,
          metadata: task.metadata,
        ),
    ], replacing: retried.map((e) => e.id));
  }

  /// Cancels every queued and in-progress task. Canceled tasks stay in the
  /// list and can be retried.
  Future<void> cancelAll() {
    _canceledIds.addAll(_runningIds);
    return repository.cancelAll(identity: identity);
  }

  /// Removes completed and canceled tasks. Failed tasks are kept so they stay
  /// visible for retry.
  Future<void> clearDone() => repository.clear(
    statuses: const {TaskStatus.completed, TaskStatus.canceled},
    identity: identity,
  );

  @override
  void dispose() {
    _disposed = true;
    _canceledIds.addAll(_runningIds);
    _activeSub?.cancel();
    _hideTimer?.cancel();
    for (final notifier in _progress.values) {
      notifier.dispose();
    }
    _progress.clear();
    currentProgress.dispose();
    suppressBubble.dispose();
    super.dispose();
  }
}
