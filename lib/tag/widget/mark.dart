import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

final Color excludedTermColor = Colors.red.shade300;

final Color anyOfTermColor = Colors.orange.shade300;

String termPrefixLabel(String prefix) => prefix == '-' ? '\u2212' : prefix;

Color? termPrefixColor(String prefix) => switch (prefix) {
  '-' => excludedTermColor,
  '~' => anyOfTermColor,
  _ => null,
};

Color tagMarkColor(
  ThemeData theme,
  String term, {
  TagPreview? preview,
  TagCategory? category,
}) {
  final String name = tagWithoutPrefix(term);
  if (poolIdOf(name) != null) {
    return TagCategory.general.colorFor(theme.brightness);
  }
  if (name.contains(':') || preview?.postCount == 0) {
    return Colors.grey;
  }
  return (TagCategory.byId(preview?.category) ?? category)?.colorFor(
        theme.brightness,
      ) ??
      theme.colorScheme.onSurface.withValues(alpha: 0.38);
}
