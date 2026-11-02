import 'package:e1547/topic/topic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 10, 2, 12);

  Topic topic({required int responses}) => Topic(
    id: 1,
    creatorId: 1,
    creator: 'starter',
    createdAt: now.subtract(const Duration(days: 2)),
    updaterId: 2,
    updater: 'replier',
    updatedAt: now.subtract(const Duration(minutes: 20)),
    title: 'Thumbnails not loading',
    responseCount: responses,
    sticky: false,
    locked: false,
    hidden: false,
    categoryId: 11,
  );

  test('the reply count leaves out the opening post', () {
    expect(topicReplies(topic(responses: 18)), 17);
    expect(topicReplies(topic(responses: 1)), 0);
  });

  test('a topic with replies names who replied last, one without names who '
      'started it', () {
    expect(
      topicMeta(topic(responses: 18), now: now),
      'replier replied · 20 min',
    );
    expect(topicMeta(topic(responses: 1), now: now), 'starter · 2 d');
  });

  test('the dock reads recent activity, or title results once searched', () {
    expect(topicParamsWords(const TopicParams()), 'Recently active');
    expect(
      topicParamsWords(const TopicParams(title: 'riolu')),
      'Topics · most recent reply',
    );
  });
}
