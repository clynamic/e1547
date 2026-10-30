import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class RatingBuilder extends StatelessWidget {
  const RatingBuilder({super.key, required this.controller});

  final QueryFieldController controller;

  @override
  Widget build(BuildContext context) {
    final String? value = metaValue(controller, 'rating');
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        MetaOption(
          label: 'Any',
          selected: value == null,
          onTap: () =>
              controller.replaceWhere((e) => isMetaKey(e, {'rating'}), []),
        ),
        for (final MapEntry(key: key, value: name) in ratingNames.entries)
          MetaOption(
            label: name,
            selected: value == key,
            onTap: () => controller.replaceWhere(
              (e) => isMetaKey(e, {'rating'}),
              ['rating:$key'],
            ),
          ),
      ],
    );
  }
}
