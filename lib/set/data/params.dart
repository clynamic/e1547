import 'package:e1547/shared/shared.dart';
import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'params.freezed.dart';

enum PostSetOrder {
  updatedAt('updated_at', 'Recently updated', 'last updated'),
  name('name', 'Name', 'by name'),
  shortname('shortname', 'Short name', 'by short name'),
  postCount('post_count', 'Most posts', 'most posts'),
  oldest('created_at', 'Oldest', 'oldest first');

  const PostSetOrder(this.value, this.label, this.words);

  final String value;
  final String label;
  final String words;
}

@freezed
abstract class PostSetParams with _$PostSetParams {
  const factory PostSetParams({
    String? name,
    String? shortname,
    String? creator,
    PostSetOrder? order,
  }) = _PostSetParams;

  const PostSetParams._();

  QueryMap toQuery() => <String, Object?>{
    'search[name]': name,
    'search[shortname]': shortname,
    'search[creator_name]': creator,
    'search[order]': (order ?? PostSetOrder.updatedAt).value,
  }.toQuery();
}

QueryMap postSetMaintainerQuery(int userId) => {'maintainer_id': '$userId'};

enum PostSetScope {
  all('All'),
  mine('Mine'),
  maintained('Maintained');

  const PostSetScope(this.label);

  final String label;
}

class PostSetScopeController extends ValueNotifier<PostSetScope> {
  PostSetScopeController() : super(PostSetScope.all);
}

class PostSetParamsController extends ValueNotifier<PostSetParams> {
  PostSetParamsController([PostSetParams? initial])
    : super(initial ?? const PostSetParams());
}
