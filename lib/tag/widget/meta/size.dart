import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class SizeBuilder extends StatelessWidget {
  const SizeBuilder({super.key, required this.controller});

  final QueryFieldController controller;

  void write(String key, String? value) => controller.replaceWhere(
    (e) => isMetaKey(e, {key}),
    [if (value != null) '$key:$value'],
  );

  @override
  Widget build(BuildContext context) {
    final String? mpixels = metaValue(controller, 'mpixels');
    final String? ratio = metaValue(controller, 'ratio');
    final String? filesize = metaValue(controller, 'filesize');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        MetaChoices<ResolutionOption>(
          label: 'Resolution',
          options: ResolutionOption.values,
          name: (e) => e.label,
          selected: ResolutionOption.values
              .where((e) => e.value == mpixels)
              .firstOrNull,
          onPick: (e) => write('mpixels', e?.value),
        ),
        MetaChoices<ShapeOption>(
          label: 'Shape',
          options: ShapeOption.values,
          name: (e) => e.label,
          selected: ratio == null ? null : ShapeOption.byValue(ratio),
          onPick: (e) => write('ratio', e?.value),
        ),
        MetaChoices<FileSizeOption>(
          label: 'File size',
          options: FileSizeOption.values,
          name: (e) => e.label,
          selected: filesize == null ? null : FileSizeOption.byValue(filesize),
          onPick: (e) => write('filesize', e?.value),
        ),
      ],
    );
  }
}
