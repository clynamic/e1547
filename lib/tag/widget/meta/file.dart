import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class FileBuilder extends StatelessWidget {
  const FileBuilder({super.key, required this.controller});

  final QueryFieldController controller;

  bool _isType(String term) =>
      metaKindOf(term) == MetaKind.file && !isMetaKey(term, {'duration'});

  @override
  Widget build(BuildContext context) {
    final Set<String> types = {
      for (final String term in controller.terms.where(_isType))
        for (final String part in [
          ...groupTerms(term),
          if (groupTerms(term).isEmpty) term,
        ])
          ?splitMeta(part)?.value,
    };
    final String? length = metaValue(controller, 'duration');

    void writeTypes(Set<String> types) => controller.replaceWhere(_isType, [
      if (types.length == 1)
        'type:${types.single}'
      else if (types.length > 1)
        '( ${types.map((e) => '~type:$e').join(' ')} )',
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const MetaLabel('Kind · pick any'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 3,
          children: [
            for (final FileKind kind in FileKind.values)
              MetaOption(
                label: kind.label,
                sub: kind.types.join(' '),
                selected: types.containsAll(kind.types),
                onTap: () => writeTypes(
                  types.containsAll(kind.types)
                      ? types.difference(kind.types.toSet())
                      : types.union(kind.types.toSet()),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const MetaLabel('Length'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            MetaOption(
              label: 'Any',
              selected: length == null,
              onTap: () => controller.replaceWhere(
                (e) => isMetaKey(e, {'duration'}),
                [],
              ),
            ),
            for (final LengthOption option in LengthOption.values)
              MetaOption(
                label: option.label,
                selected: length == option.value,
                onTap: () => controller.replaceWhere(
                  (e) => isMetaKey(e, {'duration'}),
                  ['duration:${option.value}'],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
