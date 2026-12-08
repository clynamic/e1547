// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'post.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Post _$PostFromJson(Map<String, dynamic> json) => _Post(
  id: (json['id'] as num).toInt(),
  file: json['file'] as String?,
  sample: json['sample'] as String?,
  preview: json['preview'] as String?,
  width: (json['width'] as num).toInt(),
  height: (json['height'] as num).toInt(),
  ext: json['ext'] as String,
  size: (json['size'] as num).toInt(),
  variants: (json['variants'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, e as String?),
  ),
  mp4: json['mp4'] as String?,
  tags: (json['tags'] as Map<String, dynamic>).map(
    (k, e) =>
        MapEntry(k, (e as List<dynamic>).map((e) => e as String).toList()),
  ),
  uploaderId: (json['uploader_id'] as num).toInt(),
  uploaderName: json['uploader_name'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
  score: (json['score'] as num).toInt(),
  vote: (json['vote'] as num?)?.toInt(),
  isDeleted: json['is_deleted'] as bool,
  rating: $enumDecode(_$RatingEnumMap, json['rating']),
  favCount: (json['fav_count'] as num).toInt(),
  isFavorited: json['is_favorited'] as bool,
  commentCount: (json['comment_count'] as num).toInt(),
  description: json['description'] as String,
  sources: (json['sources'] as List<dynamic>).map((e) => e as String).toList(),
  pools: (json['pools'] as List<dynamic>?)
      ?.map((e) => (e as num).toInt())
      .toList(),
  relationships: Relationships.fromJson(json['relationships']),
);

Map<String, dynamic> _$PostToJson(_Post instance) => <String, dynamic>{
  'id': instance.id,
  'file': instance.file,
  'sample': instance.sample,
  'preview': instance.preview,
  'width': instance.width,
  'height': instance.height,
  'ext': instance.ext,
  'size': instance.size,
  'variants': instance.variants,
  'mp4': instance.mp4,
  'tags': instance.tags,
  'uploader_id': instance.uploaderId,
  'uploader_name': instance.uploaderName,
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
  'score': instance.score,
  'vote': instance.vote,
  'is_deleted': instance.isDeleted,
  'rating': _$RatingEnumMap[instance.rating]!,
  'fav_count': instance.favCount,
  'is_favorited': instance.isFavorited,
  'comment_count': instance.commentCount,
  'description': instance.description,
  'sources': instance.sources,
  'pools': instance.pools,
  'relationships': instance.relationships,
};

const _$RatingEnumMap = {Rating.s: 's', Rating.q: 'q', Rating.e: 'e'};

_PartialPost _$PartialPostFromJson(Map<String, dynamic> json) => _PartialPost(
  id: (json['id'] as num).toInt(),
  file: json['file'] as String?,
  sample: json['sample'] as String?,
  preview: json['preview'] as String?,
  width: (json['width'] as num).toInt(),
  height: (json['height'] as num).toInt(),
  ext: json['ext'] as String,
  size: (json['size'] as num).toInt(),
  tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
  uploaderId: (json['uploader_id'] as num).toInt(),
  uploaderName: json['uploader_name'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
  score: (json['score'] as num).toInt(),
  vote: (json['vote'] as num?)?.toInt(),
  isDeleted: json['is_deleted'] as bool,
  rating: $enumDecode(_$RatingEnumMap, json['rating']),
  favCount: (json['fav_count'] as num).toInt(),
  isFavorited: json['is_favorited'] as bool,
  commentCount: (json['comment_count'] as num).toInt(),
  pools: (json['pools'] as List<dynamic>)
      .map((e) => (e as num).toInt())
      .toList(),
);

Map<String, dynamic> _$PartialPostToJson(_PartialPost instance) =>
    <String, dynamic>{
      'id': instance.id,
      'file': instance.file,
      'sample': instance.sample,
      'preview': instance.preview,
      'width': instance.width,
      'height': instance.height,
      'ext': instance.ext,
      'size': instance.size,
      'tags': instance.tags,
      'uploader_id': instance.uploaderId,
      'uploader_name': instance.uploaderName,
      'created_at': instance.createdAt.toIso8601String(),
      'score': instance.score,
      'vote': instance.vote,
      'is_deleted': instance.isDeleted,
      'rating': _$RatingEnumMap[instance.rating]!,
      'fav_count': instance.favCount,
      'is_favorited': instance.isFavorited,
      'comment_count': instance.commentCount,
      'pools': instance.pools,
    };

_Relationships _$RelationshipsFromJson(Map<String, dynamic> json) =>
    _Relationships(
      parentId: (json['parent_id'] as num?)?.toInt(),
      hasChildren: json['has_children'] as bool,
      hasActiveChildren: json['has_active_children'] as bool?,
      children: (json['children'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
    );

Map<String, dynamic> _$RelationshipsToJson(_Relationships instance) =>
    <String, dynamic>{
      'parent_id': instance.parentId,
      'has_children': instance.hasChildren,
      'has_active_children': instance.hasActiveChildren,
      'children': instance.children,
    };
