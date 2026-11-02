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

  test('the dock names the forum search by its mode and filters', () {
    expect(forumSearchWords(const ForumSearch()), 'Recently active');
    expect(
      forumSearchWords(const ForumSearch(text: 'riolu')),
      'Topics · most recent reply',
    );
    expect(
      forumSearchWords(
        const ForumSearch(category: TopicCategory.artTalk, pinnedFirst: true),
      ),
      'Art talk · Pinned first',
    );
    expect(
      forumSearchWords(
        const ForumSearch(
          searchIn: ForumSearchIn.posts,
          text: 'riolu',
          author: 'tester',
          topicTitle: 'tag alias',
        ),
      ),
      'Posts · by tester · in tag alias',
    );
  });

  test('titles leave pinned topics out unless pinned first is picked, posts '
      'search bodies by author and topic', () {
    expect(const ForumSearch().topicQuery()['search[is_sticky]'], 'false');
    expect(const ForumSearch(pinnedFirst: true).topicQuery(), {
      'search[order]': 'sticky',
    });
    expect(
      const ForumSearch(
        searchIn: ForumSearchIn.posts,
        text: 'riolu',
        author: 'tester',
        topicTitle: 'alias',
        category: TopicCategory.artTalk,
      ).postQuery(),
      {
        'search[body_matches]': 'riolu',
        'search[creator_name]': 'tester',
        'search[topic_title_matches]': 'alias',
        'search[topic_category_id]': '3',
      },
    );
  });

  test('the filter count and Clear cover the filters of the current mode', () {
    const ForumSearch search = ForumSearch(
      searchIn: ForumSearchIn.posts,
      text: 'riolu',
      author: 'tester',
      category: TopicCategory.artTalk,
      pinnedFirst: true,
    );
    expect(search.filterCount, 2);
    expect(search.cleared(), const ForumSearch(searchIn: ForumSearchIn.posts));
  });

  test('a forum topics link becomes a title search', () {
    expect(
      ForumSearch.fromTopicQuery(const {
        'search[title_matches]': 'tag requests',
        'search[category_id]': '5',
        'search[order]': 'sticky',
      }),
      const ForumSearch(
        text: 'tag requests',
        category: TopicCategory.offTopic,
        pinnedFirst: true,
      ),
    );
  });

  test('a forum posts link becomes a posts search', () {
    expect(
      ForumSearch.fromPostQuery(const {
        'search[body_matches]': 'thanks',
        'search[creator_name]': 'tester',
        'search[topic_title_matches]': 'release',
        'search[topic_category_id]': '11',
      }),
      const ForumSearch(
        searchIn: ForumSearchIn.posts,
        text: 'thanks',
        author: 'tester',
        topicTitle: 'release',
        category: TopicCategory.siteBugReportsAndFeatureRequests,
      ),
    );
  });
}
