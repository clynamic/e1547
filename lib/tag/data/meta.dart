import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const List<String> tagCategoryNames = [
  'general',
  'artist',
  'contributor',
  'copyright',
  'character',
  'species',
  'invalid',
  'meta',
  'lore',
];

const List<String> metatagNames = [
  'md5',
  'order',
  'limit',
  'child',
  'randseed',
  'ratinglocked',
  'notelocked',
  'statuslocked',
  'id',
  'filetype',
  'type',
  'rating',
  'description',
  'parent',
  'user',
  'user_id',
  'approver',
  'flagger',
  'deletedby',
  'delreason',
  'source',
  'status',
  'pool',
  'set',
  'search',
  'fav',
  'favoritedby',
  'note',
  'locked',
  'upvote',
  'votedup',
  'upvoted',
  'voteup',
  'downvote',
  'voteddown',
  'downvoted',
  'votedown',
  'voted',
  'vote',
  'width',
  'height',
  'mpixels',
  'ratio',
  'filesize',
  'duration',
  'score',
  'favcount',
  'date',
  'age',
  'change',
  'tagcount',
  'commenter',
  'comm',
  'noter',
  'noteupdater',
  'flagreason',
  'flagnote',
  'flaggedby',
  'gentags',
  'arttags',
  'conttags',
  'copytags',
  'chartags',
  'spectags',
  'invtags',
  'metatags',
  'lortags',
  'comment_count',
  'hassource',
  'hasdescription',
  'isparent',
  'ischild',
  'hasparent',
  'haschild',
  'haschildren',
  'inpool',
  'pending_replacements',
  'artverified',
];

const List<String> orderMetatagValues = [
  'random',
  'hot',
  'general_tags',
  'general_tags_asc',
  'artist_tags',
  'artist_tags_asc',
  'contributor_tags',
  'contributor_tags_asc',
  'copyright_tags',
  'copyright_tags_asc',
  'character_tags',
  'character_tags_asc',
  'species_tags',
  'species_tags_asc',
  'invalid_tags',
  'invalid_tags_asc',
  'meta_tags',
  'meta_tags_asc',
  'lore_tags',
  'lore_tags_asc',
  'id',
  'id_desc',
  'score',
  'score_asc',
  'md5',
  'md5_asc',
  'favcount',
  'favcount_asc',
  'note',
  'note_asc',
  'mpixels',
  'mpixels_asc',
  'filesize',
  'filesize_asc',
  'tagcount',
  'tagcount_asc',
  'change',
  'change_asc',
  'duration',
  'duration_asc',
  'created',
  'created_asc',
  'updated',
  'updated_asc',
  'comment',
  'comment_asc',
  'comment_bumped',
  'comment_bumped_asc',
  'deleted',
  'deleted_asc',
  'flagged',
  'flagged_asc',
  'comment_count',
  'comment_count_asc',
  'portrait',
  'landscape',
];

const List<String> fileTypeMetatagValues = [
  'jpg',
  'png',
  'gif',
  'swf',
  'webm',
  'mp4',
  'webp',
];

const Map<String, List<String>> staticMetatagValues = {
  'order': orderMetatagValues,
  'status': ['any', 'deleted', 'active', 'pending', 'flagged', 'modqueue'],
  'rating': ['safe', 'questionable', 'explicit'],
  'locked': ['rating', 'note', 'status'],
  'child': ['any', 'none'],
  'parent': ['any', 'none'],
  'filetype': fileTypeMetatagValues,
  'type': fileTypeMetatagValues,
};

const Map<String, String> fileTypeAliases = {'flash': 'swf'};

const Set<String> userMetatagNames = {
  'user',
  'approver',
  'commenter',
  'comm',
  'noter',
  'noteupdater',
  'fav',
  'favoritedby',
  'flagger',
  'flaggedby',
  'deleter',
  'deletedby',
  'upvote',
  'downvote',
};

const int metatagSuggestionLimit = 10;

const int suggestionMinLength = 3;

class TagSuggestion {
  const TagSuggestion({
    required this.name,
    this.category,
    this.count,
    this.complete = true,
  });

  final String name;
  final int? category;
  final int? count;
  final bool complete;
}

typedef MetatagTerm = ({String prefix, String? metatag, String value});

MetatagTerm splitMetatagTerm(String term) {
  final String prefix = RegExp('^[-~]*').stringMatch(term) ?? '';
  final String rest = term.substring(prefix.length);
  final int colon = rest.indexOf(':');
  if (colon > 0) {
    final String name = rest.substring(0, colon).toLowerCase();
    if (metatagNames.contains(name) ||
        userMetatagNames.contains(name) ||
        tagCategoryNames.contains(name)) {
      return (prefix: prefix, metatag: name, value: rest.substring(colon + 1));
    }
  }
  return (prefix: prefix, metatag: null, value: rest);
}

List<String> staticMetatagMatches(String metatag, String value) {
  final List<String>? options = staticMetatagValues[metatag];
  if (options == null) return const [];
  String typed = value.trim().toLowerCase();
  if (metatag == 'filetype' || metatag == 'type') {
    typed = fileTypeAliases[typed] ?? typed;
  }
  final List<String> matches = [
    for (final String option in options)
      if (typed.isEmpty || option.startsWith(typed)) '$metatag:$option',
  ]..sort();
  return matches.take(metatagSuggestionLimit).toList();
}

List<String> metatagNameMatches(String typed) {
  final String value = typed.trim().toLowerCase();
  if (value.length < suggestionMinLength) return const [];
  return [
    for (final String name in metatagNames)
      if (name.startsWith(value)) '$name:',
  ];
}

enum MetaKind {
  date('Date', Icons.event),
  counts('Counts', Icons.trending_up),
  order('Order', Icons.sort),
  rating('Rating', Icons.shield_outlined),
  file('File type', Icons.insert_drive_file_outlined),
  size('Size & shape', Icons.aspect_ratio),
  people('People', Icons.person_outline),
  pools('Pools', Icons.photo_library),
  sets('Sets', Icons.folder),
  properties('Properties', Icons.tune),
  family('Parent & child', Icons.account_tree_outlined),
  status('Status', Icons.flag_outlined),
  text('Text & source', Icons.notes);

  const MetaKind(this.label, this.icon);

  final String label;
  final IconData icon;
}

enum CountKind {
  score('Score', 'score'),
  favorites('Favorites', 'favcount'),
  comments('Comments', 'comment_count'),
  tags('Tags', 'tagcount');

  const CountKind(this.label, this.key);

  final String label;
  final String key;

  static CountKind? byKey(String key) =>
      values.where((e) => e.key == key).firstOrNull;
}

enum MetaOrder {
  newest('Newest', 'id', 'Newest first', 'Oldest first'),
  score('Score', 'score', 'Highest score first', 'Lowest score first'),
  favorites(
    'Favorites',
    'favcount',
    'Most favourited first',
    'Least favourited first',
  ),
  comments(
    'Comments',
    'comment_count',
    'Most comments first',
    'Fewest comments first',
  ),
  bumped(
    'Last commented',
    'comment_bumped',
    'Latest comments first',
    'Earliest comments first',
  ),
  resolution(
    'Resolution',
    'mpixels',
    'Highest resolution first',
    'Lowest resolution first',
  ),
  filesize(
    'File size',
    'filesize',
    'Largest files first',
    'Smallest files first',
  ),
  duration('Duration', 'duration', 'Longest first', 'Shortest first'),
  random('Random', 'random', 'A random order', null),
  hot('Hot', 'rank', 'Hottest first', null);

  const MetaOrder(this.label, this.key, this.highest, this.lowest);

  final String label;
  final String key;
  final String highest;
  final String? lowest;

  bool get directed => lowest != null;

  String value({required bool lowest}) => switch (this) {
    newest => lowest ? 'id' : 'id_desc',
    _ when directed && lowest => '${key}_asc',
    _ => key,
  };

  String words({required bool lowest}) =>
      (directed && lowest ? this.lowest : null) ?? highest;

  static MetaOrder? byKey(String key) =>
      values.where((e) => e.key == key).firstOrNull;

  static ({MetaOrder order, bool lowest})? parse(String value) {
    final MetaOrder? order = byKey(
      value.replaceAll(RegExp(r'_(asc|desc)$'), ''),
    );
    if (order == null) return null;
    return (
      order: order,
      lowest: value.endsWith('_asc') || (order == newest && value == 'id'),
    );
  }

  String? term({required bool lowest}) {
    if (this == newest && !lowest) return null;
    return 'order:$key${directed && lowest ? '_asc' : ''}';
  }
}

enum DatePreset {
  today('Today', 'day', 'past day'),
  week('Past week', 'week', 'past week'),
  month('Past month', 'month', 'past month'),
  year('Past year', 'year', 'past year'),
  lastMonth('Last month', 'yestermonth', 'last month'),
  lastYear('Last year', 'yesteryear', 'last year');

  const DatePreset(this.label, this.value, this.words);

  final String label;
  final String value;
  final String words;

  static DatePreset? byValue(String value) =>
      values.where((e) => e.value == value).firstOrNull;
}

const Map<String, String> metaNames = {
  'order': 'Sort the results',
  'rating': 'Safe, questionable or explicit',
  'date': 'When it was posted',
  'score': 'Its score',
  'favcount': 'How often it was favourited',
  'comment_count': 'How many comments it has',
  'tagcount': 'How many tags it has',
  'type': 'Its file type',
  'duration': 'How long a video runs',
  'mpixels': 'Its resolution in megapixels',
  'ratio': 'Its width against its height',
  'filesize': 'Its file size',
  'fav': 'Favourited by someone',
  'votedup': 'Upvoted by someone',
  'voteddown': 'Downvoted by someone',
  'user': 'Uploaded by someone',
  'commenter': 'Commented on by someone',
  'noter': 'Noted by someone',
  'pool': 'In a pool',
  'set': 'In a set',
  'inpool': 'In any pool, or in none',
  'status': 'Pending, flagged or deleted',
  'parent': 'Children of a post',
  'ischild': 'Has a parent, or has none',
  'isparent': 'Has children, or has none',
  'source': 'Its source',
  'hassource': 'Has a source, or has none',
  'description': 'Its description',
  'hasdescription': 'Has a description, or has none',
  'artverified': 'By a verified artist',
};

const Map<String, String> ratingNames = {
  's': 'Safe',
  'q': 'Questionable',
  'e': 'Explicit',
};

final DateFormat metaDateFormat = DateFormat('yyyy-MM-dd');
final DateFormat metaDateWords = DateFormat.MMMd();

TagValue? splitMeta(String term) {
  if (!term.contains(':')) return null;
  final TagValue tag = TagValue.parse(tagWithoutPrefix(term));
  return tag.name.isEmpty ? null : tag;
}

List<String> groupTerms(String term) => switch (parseTagNodes(term)) {
  [TagGroup(:final children)] => children.map((e) => e.toString()).toList(),
  _ => const [],
};

MetaKind? metaKindOf(String term) {
  final List<String> group = groupTerms(term);
  if (group.isNotEmpty) {
    final Set<MetaKind?> kinds = group.map(metaKindOf).toSet();
    return kinds.length == 1 ? kinds.single : null;
  }
  final meta = splitMeta(term);
  if (meta == null) return null;
  return switch (meta.name) {
    'date' => MetaKind.date,
    'score' || 'favcount' || 'comment_count' || 'tagcount' => MetaKind.counts,
    'order' => MetaKind.order,
    'rating' => MetaKind.rating,
    'type' || 'filetype' || 'duration' => MetaKind.file,
    'mpixels' || 'ratio' || 'filesize' => MetaKind.size,
    'fav' ||
    'votedup' ||
    'voteddown' ||
    'user' ||
    'commenter' ||
    'noter' => MetaKind.people,
    'pool' => MetaKind.pools,
    'set' => MetaKind.sets,
    'inpool' || 'artverified' => MetaKind.properties,
    'ischild' || 'isparent' || 'parent' => MetaKind.family,
    'status' => MetaKind.status,
    'hassource' ||
    'hasdescription' ||
    'source' ||
    'description' => MetaKind.text,
    _ => null,
  };
}

String rangeWords(String value) {
  if (value.startsWith('>=')) return '≥ ${value.substring(2)}';
  if (value.startsWith('<=')) return '≤ ${value.substring(2)}';
  if (value.startsWith('>')) return '> ${value.substring(1)}';
  if (value.startsWith('<')) return '< ${value.substring(1)}';
  if (value.startsWith('..')) return '≤ ${value.substring(2)}';
  if (value.endsWith('..')) return '≥ ${value.substring(0, value.length - 2)}';
  if (value.contains('..')) {
    final List<String> parts = value.split('..');
    return '${parts[0]} to ${parts[1]}';
  }
  return value;
}

String? dateWords(String value) {
  final DatePreset? preset = DatePreset.byValue(value);
  if (preset != null) return preset.words;
  String? day(String text) {
    final DateTime? date = DateTime.tryParse(text);
    return date == null ? null : metaDateWords.format(date);
  }

  if (value.contains('..')) {
    final List<String> parts = value.split('..');
    final String? from = day(parts[0]);
    final String? to = day(parts[1]);
    if (from == null || to == null) return null;
    return '$from to $to';
  }
  return day(value);
}

String? metaWords(String term) {
  final List<String> group = groupTerms(term);
  if (group.isNotEmpty) return groupWords(group);
  final meta = splitMeta(term);
  if (meta == null) return null;
  final String value = meta.value;
  return switch (meta.name) {
    'date' => dateWords(value),
    'score' || 'favcount' || 'comment_count' || 'tagcount' =>
      '${CountKind.byKey(meta.name)!.label.toLowerCase()} '
          '${rangeWords(value)}',
    'order' => switch (MetaOrder.parse(value)) {
      (:final MetaOrder order, :final bool lowest) =>
        order.words(lowest: lowest).toLowerCase(),
      null => null,
    },
    'rating' => ratingNames[value]?.toLowerCase(),
    'type' || 'filetype' => fileTypeWords([value]),
    'duration' =>
      LengthOption.byValue(value)?.words ?? '${rangeWords(value)} s',
    'mpixels' => '${rangeWords(value)} MP',
    'ratio' => ShapeOption.byValue(value)?.label.toLowerCase(),
    'filesize' => FileSizeOption.byValue(value)?.words,
    'fav' || 'votedup' || 'voteddown' || 'user' || 'commenter' || 'noter' =>
      '${PeopleRelation.byKey(meta.name)!.words} '
          '${value.replaceAll('_', ' ')}',
    'inpool' ||
    'hassource' ||
    'hasdescription' ||
    'ischild' ||
    'isparent' ||
    'artverified' => switch (value.toLowerCase()) {
      'true' => PostProperty.byKey(meta.name)!.yes,
      'false' => PostProperty.byKey(meta.name)!.no,
      _ => null,
    },
    'pool' => int.tryParse(value) == null ? value.replaceAll('_', ' ') : null,
    'set' => value.replaceAll('_', ' '),
    'status' => switch (PostStatus.byValue(value)) {
      PostStatus.any => 'any status',
      final PostStatus status => status.label.toLowerCase(),
      null => null,
    },
    _ => null,
  };
}

enum FileKind {
  images('Images', ['jpg', 'png', 'webp']),
  animated('Animated', ['gif', 'apng']),
  videos('Videos', ['mp4', 'webm']),
  flash('Flash', ['swf']);

  const FileKind(this.label, this.types);

  final String label;
  final List<String> types;
}

enum LengthOption {
  short('Under 30 s', '<30', 'under 30 s'),
  medium('30 s to 2 min', '30..120', '30 s to 2 min'),
  long('Over 2 min', '>120', 'over 2 min');

  const LengthOption(this.label, this.value, this.words);

  final String label;
  final String value;
  final String words;

  static LengthOption? byValue(String value) =>
      values.where((e) => e.value == value).firstOrNull;
}

enum ResolutionOption {
  one('≥ 1 MP', '>=1'),
  four('≥ 4 MP', '>=4'),
  sixteen('≥ 16 MP', '>=16');

  const ResolutionOption(this.label, this.value);

  final String label;
  final String value;
}

enum ShapeOption {
  portrait('Portrait', '<1'),
  square('Square', '1'),
  landscape('Landscape', '>1');

  const ShapeOption(this.label, this.value);

  final String label;
  final String value;

  static ShapeOption? byValue(String value) =>
      values.where((e) => e.value == value).firstOrNull;
}

enum FileSizeOption {
  two('Under 2 MB', '<2MB', 'under 2 MB'),
  ten('Under 10 MB', '<10MB', 'under 10 MB');

  const FileSizeOption(this.label, this.value, this.words);

  final String label;
  final String value;
  final String words;

  static FileSizeOption? byValue(String value) =>
      values.where((e) => e.value == value).firstOrNull;
}

enum PeopleRelation {
  favorited('Favorited', 'fav', 'favorited by'),
  upvoted('Upvoted', 'votedup', 'upvoted by'),
  downvoted('Downvoted', 'voteddown', 'downvoted by'),
  uploaded('Uploaded', 'user', 'uploaded by'),
  commented('Commented on', 'commenter', 'commented on by'),
  noted('Noted', 'noter', 'noted by');

  const PeopleRelation(this.label, this.key, this.words);

  final String label;
  final String key;
  final String words;

  static PeopleRelation? byKey(String key) =>
      values.where((e) => e.key == key).firstOrNull;
}

enum PostProperty {
  inPool('In a pool', 'inpool', 'in a pool', 'not in a pool'),
  hasSource('Has source', 'hassource', 'has source', 'no source'),
  hasDescription(
    'Has description',
    'hasdescription',
    'has description',
    'no description',
  ),
  hasParent('Has parent', 'ischild', 'has parent', 'no parent'),
  hasChildren('Has children', 'isparent', 'has children', 'no children'),
  verified('Verified artist', 'artverified', 'verified artist', 'unverified');

  const PostProperty(this.label, this.key, this.yes, this.no);

  final String label;
  final String key;
  final String yes;
  final String no;

  static PostProperty? byKey(String key) =>
      values.where((e) => e.key == key).firstOrNull;
}

enum PostStatus {
  active('Active', null),
  pending('Pending', 'pending'),
  flagged('Flagged', 'flagged'),
  deleted('Deleted', 'deleted'),
  any('Any', 'any');

  const PostStatus(this.label, this.value);

  final String label;
  final String? value;

  static PostStatus? byValue(String value) =>
      values.where((e) => e.value == value).firstOrNull;
}

String? fileTypeWords(List<String> types) {
  for (final FileKind kind in FileKind.values) {
    if (kind.types.toSet().containsAll(types) &&
        types.toSet().containsAll(kind.types)) {
      return kind.label.toLowerCase();
    }
  }
  return types.join(' or ');
}

String? groupWords(List<String> terms) {
  final List<TagValue?> metas = terms.map((e) => splitMeta(e)).toList();
  if (metas.isEmpty || metas.any((e) => e == null)) return null;
  if (metas.every((e) => e!.name == 'type' || e.name == 'filetype')) {
    return fileTypeWords(metas.map((e) => e!.value).toList());
  }
  return null;
}
