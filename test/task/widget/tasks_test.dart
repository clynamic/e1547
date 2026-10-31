import 'package:dio/dio.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/task/task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../_support/environment.dart';
import '../../_support/harness.dart';
import '../../_support/images.dart';
import '../../_support/posts.dart';

class RecordingTasksController extends TasksController {
  RecordingTasksController({
    required super.repository,
    required super.client,
    required super.cacheManager,
    required super.settings,
    required super.identity,
  });

  final List<String> calls = [];

  @override
  Future<void> cancelAll() async => calls.add('cancel all');

  @override
  Future<void> cancel(int taskId) async => calls.add('cancel $taskId');

  @override
  Future<void> retryAll(Iterable<int> taskIds) async =>
      calls.addAll(taskIds.map((id) => 'retry $id'));

  @override
  Future<void> dismiss(int taskId) async => calls.add('remove $taskId');
}

Task sampleTask({
  int id = 1,
  TaskAction action = TaskAction.download,
  TaskStatus status = TaskStatus.pending,
  String? error,
  DateTime? createdAt,
  DateTime? completedAt,
  String? subject,
}) => Task(
  id: id,
  action: action,
  postId: 100 + id,
  status: status,
  error: error,
  createdAt: createdAt ?? DateTime(2026, 1, 1, 12, id),
  completedAt: completedAt,
  metadata: subject == null ? null : TaskMetadata(subject: subject),
);

void main() {
  test('tasks name what runs, what failed and what was canceled', () {
    expect(tasksWords(running: 0, failed: 0), 'Nothing running');
    expect(
      tasksWords(running: 3, failed: 1, canceled: 2),
      '3 running · 1 failed · 2 canceled',
    );
    expect(
      tasksWords(running: 0, failed: 1, canceled: 3),
      '1 failed · 3 canceled',
    );
  });

  test('a waiting task says its place in line after the running one', () {
    expect(queueWords(0), 'Next in line');
    expect(queueWords(1), 'Third in line');
    expect(queueWords(3), 'Fifth in line');
    expect(queueWords(10), '12th in line');
    expect(queueWords(19), '21st in line');
  });

  test('places in line count the waiting tasks by when they were queued', () {
    final Map<int, int> ahead = tasksAhead([
      sampleTask(id: 3, createdAt: DateTime(2026, 1, 3)),
      sampleTask(status: TaskStatus.running, createdAt: DateTime(2026)),
      sampleTask(id: 2, createdAt: DateTime(2026, 1, 2)),
      sampleTask(id: 4, status: TaskStatus.failed),
    ]);

    expect(ahead, {2: 0, 3: 1});
  });

  test('a task line says what is in the post, then how far along it is', () {
    final DateTime now = DateTime(2026, 1, 1, 13);

    expect(
      taskSubtitle(
        sampleTask(
          status: TaskStatus.completed,
          subject: 'riolu, by nullma',
          completedAt: now.subtract(const Duration(minutes: 5)),
        ),
        now: now,
      ),
      'riolu, by nullma · 5 min',
    );
    expect(
      taskSubtitle(
        sampleTask(status: TaskStatus.running, subject: 'riolu, by nullma'),
        progress: 0.6,
      ),
      'riolu, by nullma · 60%',
    );
    expect(
      taskSubtitle(
        sampleTask(status: TaskStatus.failed, error: 'The site did not answer'),
      ),
      'The site did not answer',
    );
    expect(taskSubtitle(sampleTask(), ahead: 1), 'Third in line');
    expect(
      taskSubtitle(sampleTask(id: 7, status: TaskStatus.running)),
      'Post #107',
    );
  });

  test('a task title names the action and how it went', () {
    expect(
      taskTitle(TaskAction.download, TaskStatus.pending),
      'Waiting to download',
    );
    expect(
      taskTitle(TaskAction.favorite, TaskStatus.failed),
      'Favorite failed',
    );
    expect(
      taskTitle(TaskAction.download, TaskStatus.canceled),
      'Download canceled',
    );
    expect(taskTitle(TaskAction.favorite, TaskStatus.completed), 'Favorited');
  });

  test('a post is told by two characters and its first artist', () {
    expect(
      postSubject(
        samplePost(
          tags: {
            'character': ['riolu', 'lucario', 'red_fox'],
            'artist': ['nullma', 'pixel_paw'],
          },
        ),
      ),
      'riolu, lucario, by nullma',
    );
    expect(
      postSubject(
        samplePost(
          tags: {
            'artist': ['pixel_paw'],
          },
        ),
      ),
      'by pixel paw',
    );
    expect(postSubject(samplePost()), isNull);
  });

  test('a failure is told by whether the site answered', () {
    final RequestOptions request = RequestOptions(path: '/posts.json');

    expect(
      taskFailureWords(DioException(requestOptions: request)),
      'The site did not answer',
    );
    expect(
      taskFailureWords(
        DioException(
          requestOptions: request,
          response: Response(requestOptions: request, statusCode: 500),
        ),
      ),
      'The site answered with an error',
    );
  });

  test('a selection of one kind names the kind, a mix counts each', () {
    expect(
      taskSelectionWords([sampleTask(status: TaskStatus.completed)]),
      'Done',
    );
    expect(
      taskSelectionWords([
        sampleTask(status: TaskStatus.running),
        sampleTask(id: 2),
        sampleTask(id: 3, status: TaskStatus.failed),
      ]),
      '2 running · 1 failed',
    );
  });

  group('with a controller', () {
    setUpAll(initializeTestApp);

    late TestEnvironment env;
    late RecordingTasksController controller;

    setUp(() async {
      env = await TestEnvironment.start();
      controller = RecordingTasksController(
        repository: TaskRepository(database: env.sqlite),
        client: env.client,
        cacheManager: const NoImageCacheManager(),
        settings: env.settings,
        identity: env.client.identity.id,
      );
    });

    tearDown(() async {
      controller.dispose();
      await env.dispose();
    });

    testWidgets('a selection offers only the actions that apply to it', (
      tester,
    ) async {
      final List<Task> tasks = [
        sampleTask(status: TaskStatus.running),
        sampleTask(id: 2, status: TaskStatus.failed),
        sampleTask(id: 3, status: TaskStatus.completed),
      ];
      late SelectionLayoutData<Task> data;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SelectionLayout<Task>(
              items: tasks,
              keyOf: (task) => task.id,
              child: Builder(
                builder: (context) {
                  data = SelectionLayout.of<Task>(context);
                  return TaskSelectionBar(
                    selection: data,
                    controller: controller,
                  );
                },
              ),
            ),
          ),
        ),
      );
      data.onChanged({tasks[2]});
      await tester.pump();

      expect(find.text('1 task'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
      expect(find.text('Retry'), findsNothing);

      data.onChanged(tasks.toSet());
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump();

      expect(find.text('Remove'), findsNothing);
      expect(controller.calls, ['cancel 1']);
    });

    testWidgets('Undo after Cancel all queues the tasks again in order', (
      tester,
    ) async {
      final List<Task> tasks = [
        sampleTask(id: 5, createdAt: DateTime(2026, 1, 2)),
        sampleTask(
          id: 4,
          status: TaskStatus.running,
          createdAt: DateTime(2026),
        ),
        sampleTask(id: 6, status: TaskStatus.completed),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => cancelAllTasks(context, controller, tasks),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(find.text('2 tasks canceled'), findsOneWidget);
      expect(controller.calls, ['cancel all']);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(controller.calls, ['cancel all', 'retry 4', 'retry 5']);
    });
  });
}
