import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class CountsBuilder extends StatefulWidget {
  const CountsBuilder({super.key, required this.controller});

  final QueryFieldController controller;

  @override
  State<CountsBuilder> createState() => _CountsBuilderState();
}

class _CountsBuilderState extends State<CountsBuilder> {
  late CountKind kind =
      widget.controller.terms
          .map(splitMeta)
          .map((e) => e == null ? null : CountKind.byKey(e.name))
          .whereType<CountKind>()
          .firstOrNull ??
      CountKind.score;

  static const List<int> presets = [10, 50, 100, 500, 1000];

  ({int? min, int? max}) bounds() {
    final String? value = metaValue(widget.controller, kind.key);
    if (value == null) return (min: null, max: null);
    if (value.startsWith('>=')) {
      return (min: int.tryParse(value.substring(2)), max: null);
    }
    if (value.startsWith('<=')) {
      return (min: null, max: int.tryParse(value.substring(2)));
    }
    if (value.contains('..')) {
      final List<String> parts = value.split('..');
      return (min: int.tryParse(parts[0]), max: int.tryParse(parts[1]));
    }
    final int? exact = int.tryParse(value);
    return (min: exact, max: exact);
  }

  void write(int? min, int? max) =>
      widget.controller.replaceWhere((e) => isMetaKey(e, {kind.key}), [
        if (min != null && max != null)
          '${kind.key}:$min..$max'
        else if (min != null)
          '${kind.key}:>=$min'
        else if (max != null)
          '${kind.key}:<=$max',
      ]);

  Future<void> edit({required bool lower}) async {
    final bounds = this.bounds();
    final String? result = await showDialog<String>(
      context: context,
      builder: (context) => TextInputDialog(
        title: lower ? 'At least' : 'At most',
        initial: '${(lower ? bounds.min : bounds.max) ?? ''}',
        keyboardType: TextInputType.number,
        actions: const [('No limit', '')],
      ),
    );
    if (result == null) return;
    final int? value = int.tryParse(result);
    if (lower) {
      write(value, bounds.max);
    } else {
      write(bounds.min, value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bounds = this.bounds();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        MetaSegments<CountKind>(
          values: CountKind.values,
          label: (e) => e.label,
          selected: kind,
          onPick: (value) => setState(() => kind = value),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: MetaField(
                label: 'At least',
                value: bounds.min?.toString(),
                placeholder: 'No limit',
                onTap: () => edit(lower: true),
              ),
            ),
            Expanded(
              child: MetaField(
                label: 'At most',
                value: bounds.max?.toString(),
                placeholder: 'No limit',
                onTap: () => edit(lower: false),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final int preset in presets)
              MetaOption(
                label: '≥ $preset',
                selected: bounds.min == preset && bounds.max == null,
                onTap: () => write(
                  bounds.min == preset && bounds.max == null ? null : preset,
                  null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
