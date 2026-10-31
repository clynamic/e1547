import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: AppStyle.of(context).line)),
    ),
    child: InkWell(
      onTap: () => onChanged(!value),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 16,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16)),
                    if (subtitle case final subtitle?)
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: dimTextColor(context),
                        ),
                      ),
                  ],
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    ),
  );
}

class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.title,
    required this.values,
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final String title;
  final List<T> values;
  final String Function(T value) label;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: AppStyle.of(context).line)),
    ),
    child: Padding(
      padding: const EdgeInsets.only(left: 16, top: 10, right: 16, bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(title, style: const TextStyle(fontSize: 16)),
          Segments<T>(
            values: values,
            label: label,
            selected: selected,
            onPick: onPick,
          ),
        ],
      ),
    ),
  );
}

class CountRow extends StatelessWidget {
  const CountRow({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget step(IconData icon, String tooltip, int? to) => IconButton(
      tooltip: tooltip,
      onPressed: to == null ? null : () => onChanged(to),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(36),
        minimumSize: const Size.square(36),
        padding: EdgeInsets.zero,
        side: BorderSide(color: AppStyle.of(context).outline),
      ),
      icon: Icon(icon, size: 20),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppStyle.of(context).line)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 16,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16)),
                    if (subtitle case final subtitle?)
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: dimTextColor(context),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                spacing: 14,
                children: [
                  step(Icons.remove, 'Fewer', value > min ? value - 1 : null),
                  SizedBox(
                    width: 12,
                    child: Text(
                      '$value',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                  step(Icons.add, 'More', value < max ? value + 1 : null),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
