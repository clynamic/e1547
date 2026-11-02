part of 'set.dart';

class PostSetGhost extends PostSet with Ghost {
  const PostSetGhost([this.index = 0]) : super._();

  @override
  final int index;

  @override
  int get id => -1 - index;

  @override
  String get name => words(1, 1, 3);

  @override
  String get shortname => words(2, 1);

  @override
  String get description => '';

  @override
  bool get public => true;

  @override
  int get creatorId => -1;

  @override
  List<int> get postIds => const [];

  @override
  int get postCount => 10 + count(3, 200);

  @override
  DateTime get createdAt => DateTime(2000 + count(4, 20));

  @override
  DateTime get updatedAt => DateTime(2000 + count(5, 20));

  @override
  $PostSetCopyWith<PostSet> get copyWith =>
      throw GhostsAreIntangibleError(this, 'Cannot copy a ghost.');

  @override
  Map<String, dynamic> toJson() =>
      throw GhostsAreIntangibleError(this, 'Cannot convert a ghost to json.');
}
