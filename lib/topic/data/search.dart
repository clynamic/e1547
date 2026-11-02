import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/foundation.dart';

enum ForumSearchIn {
  titles('Titles'),
  posts('Posts');

  const ForumSearchIn(this.label);

  final String label;
}

const Object _keep = Object();

@immutable
class ForumSearch {
  const ForumSearch({
    this.searchIn = ForumSearchIn.titles,
    this.text,
    this.category,
    this.pinnedFirst = false,
    this.author,
    this.topicTitle,
  });

  factory ForumSearch.fromTopicQuery(QueryMap? query) => ForumSearch(
    text: query?['search[title_matches]'],
    category: _category(query?['search[category_id]']),
    pinnedFirst: query?['search[order]'] == 'sticky',
  );

  factory ForumSearch.fromPostQuery(QueryMap? query) => ForumSearch(
    searchIn: ForumSearchIn.posts,
    text: query?['search[body_matches]'],
    author: query?['search[creator_name]'],
    topicTitle: query?['search[topic_title_matches]'],
    category: _category(query?['search[topic_category_id]']),
  );

  static TopicCategory? _category(String? id) =>
      TopicCategory.byId(int.tryParse(id ?? '') ?? -1);

  final ForumSearchIn searchIn;
  final String? text;
  final TopicCategory? category;
  final bool pinnedFirst;
  final String? author;
  final String? topicTitle;

  ForumSearch copyWith({
    ForumSearchIn? searchIn,
    Object? text = _keep,
    Object? category = _keep,
    bool? pinnedFirst,
    Object? author = _keep,
    Object? topicTitle = _keep,
  }) => ForumSearch(
    searchIn: searchIn ?? this.searchIn,
    text: identical(text, _keep) ? this.text : text as String?,
    category: identical(category, _keep)
        ? this.category
        : category as TopicCategory?,
    pinnedFirst: pinnedFirst ?? this.pinnedFirst,
    author: identical(author, _keep) ? this.author : author as String?,
    topicTitle: identical(topicTitle, _keep)
        ? this.topicTitle
        : topicTitle as String?,
  );

  int get filterCount => switch (searchIn) {
    ForumSearchIn.titles => [category != null, pinnedFirst],
    ForumSearchIn.posts => [
      category != null,
      author != null,
      topicTitle != null,
    ],
  }.where((e) => e).length;

  ForumSearch cleared() => ForumSearch(searchIn: searchIn);

  QueryMap topicQuery() => <String, Object?>{
    'search[title_matches]': text,
    'search[category_id]': category?.id,
    if (pinnedFirst) 'search[order]': 'sticky' else 'search[is_sticky]': false,
  }.toQuery();

  QueryMap postQuery() => <String, Object?>{
    'search[body_matches]': text,
    'search[creator_name]': author,
    'search[topic_title_matches]': topicTitle,
    'search[topic_category_id]': category?.id,
  }.toQuery();

  @override
  bool operator ==(Object other) =>
      other is ForumSearch &&
      other.searchIn == searchIn &&
      other.text == text &&
      other.category == category &&
      other.pinnedFirst == pinnedFirst &&
      other.author == author &&
      other.topicTitle == topicTitle;

  @override
  int get hashCode =>
      Object.hash(searchIn, text, category, pinnedFirst, author, topicTitle);
}

class ForumSearchController extends ValueNotifier<ForumSearch> {
  ForumSearchController([ForumSearch? initial])
    : super(initial ?? const ForumSearch());

  void update(ForumSearch Function(ForumSearch) updater) =>
      value = updater(value);
}
