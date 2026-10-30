import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class DateBuilder extends StatelessWidget {
  const DateBuilder({super.key, required this.controller});

  final QueryFieldController controller;

  @override
  Widget build(BuildContext context) {
    final String? value = metaValue(controller, 'date');
    final List<String> range = value != null && value.contains('..')
        ? value.split('..')
        : const [];
    final DateTime? from = range.isEmpty ? null : DateTime.tryParse(range[0]);
    final DateTime? to = range.isEmpty ? null : DateTime.tryParse(range[1]);

    void write(String? value) => controller.replaceWhere(
      (e) => isMetaKey(e, {'date'}),
      [if (value != null) 'date:$value'],
    );

    Future<void> pick({required bool start}) async {
      final DateTime now = DateTime.now();
      final DateTime? picked = await showDatePicker(
        context: context,
        firstDate: DateTime(2007),
        lastDate: now,
        initialDate: (start ? from : to) ?? now,
      );
      if (picked == null) return;
      final DateTime begin = start ? picked : from ?? picked;
      final DateTime end = start ? to ?? now : picked;
      write('${metaDateFormat.format(begin)}..${metaDateFormat.format(end)}');
    }

    final String yesterday = metaDateFormat.format(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const MetaLabel('Uploaded'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final DatePreset preset in DatePreset.values.take(1))
              MetaOption(
                label: preset.label,
                selected: value == preset.value,
                onTap: () => write(value == preset.value ? null : preset.value),
              ),
            MetaOption(
              label: 'Yesterday',
              selected: value == yesterday,
              onTap: () => write(value == yesterday ? null : yesterday),
            ),
            for (final DatePreset preset in DatePreset.values.skip(1))
              MetaOption(
                label: preset.label,
                selected: value == preset.value,
                onTap: () => write(value == preset.value ? null : preset.value),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const MetaLabel('Between'),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: MetaField(
                label: 'From',
                value: from == null ? null : metaDateWords.format(from),
                placeholder: 'Any',
                onTap: () => pick(start: true),
              ),
            ),
            Expanded(
              child: MetaField(
                label: 'To',
                value: to == null ? null : metaDateWords.format(to),
                placeholder: 'Today',
                onTap: () => pick(start: false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
