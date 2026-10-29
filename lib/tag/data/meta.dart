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
  pools('Pools & sets', Icons.collections_outlined),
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
  newest('Newest', 'id'),
  score('Score', 'score'),
  favorites('Favorites', 'favcount'),
  comments('Comments', 'comment_count'),
  bumped('Last commented', 'comment_bumped'),
  resolution('Resolution', 'mpixels'),
  filesize('File size', 'filesize'),
  duration('Duration', 'duration'),
  random('Random', 'random'),
  hot('Hot', 'rank');

  const MetaOrder(this.label, this.key);

  final String label;
  final String key;

  bool get directed => this != random && this != hot;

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

const Map<String, String> ratingNames = {
  's': 'Safe',
  'q': 'Questionable',
  'e': 'Explicit',
};

final DateFormat metaDateFormat = DateFormat('yyyy-MM-dd');
final DateFormat metaDateWords = DateFormat.MMMd();

({String key, String value})? splitMeta(String term) {
  final String body = term.startsWith('-') || term.startsWith('~')
      ? term.substring(1)
      : term;
  final int colon = body.indexOf(':');
  if (colon <= 0) return null;
  return (key: body.substring(0, colon), value: body.substring(colon + 1));
}

MetaKind? metaKindOf(String term) {
  final meta = splitMeta(term);
  if (meta == null) return null;
  return switch (meta.key) {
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
    'pool' || 'set' => MetaKind.pools,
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
  final meta = splitMeta(term);
  if (meta == null) return null;
  final String value = meta.value;
  return switch (meta.key) {
    'date' => dateWords(value),
    'score' || 'favcount' || 'comment_count' || 'tagcount' =>
      '${CountKind.byKey(meta.key)!.label.toLowerCase()} '
          '${rangeWords(value)}',
    'order' => switch (MetaOrder.parse(value)) {
      (order: MetaOrder.random, lowest: _) => 'random order',
      (order: MetaOrder.newest, :final bool lowest) =>
        lowest ? 'oldest first' : 'newest first',
      (:final MetaOrder order, :final bool lowest) =>
        lowest
            ? 'by ${order.label.toLowerCase()}, lowest first'
            : 'by ${order.label.toLowerCase()}',
      null => null,
    },
    'rating' => ratingNames[value]?.toLowerCase(),
    _ => null,
  };
}
