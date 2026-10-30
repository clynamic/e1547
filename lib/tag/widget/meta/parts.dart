import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class MetaLabel extends StatelessWidget {
  const MetaLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 12, color: dimTextColor(context)));
}

class MetaOption extends StatelessWidget {
  const MetaOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.sub,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return Material(
      color: selected ? accent.withValues(alpha: 0.16) : wellColor(theme),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        side: BorderSide(color: selected ? accent : Colors.transparent),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: Container(
          constraints: BoxConstraints(minHeight: sub == null ? 36 : 52),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: selected ? accent : null)),
              if (sub != null)
                Text(
                  sub!,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: dimTextColor(context),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class MetaSegments<T> extends StatelessWidget {
  const MetaSegments({
    super.key,
    required this.values,
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final List<T> values;
  final String Function(T value) label;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: wellColor(theme),
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      ),
      child: Row(
        spacing: 3,
        children: [
          for (final T value in values)
            Expanded(
              child: Material(
                color: value == selected
                    ? accent.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                child: InkWell(
                  onTap: () => onPick(value),
                  borderRadius: BorderRadius.circular(
                    AppStyle.of(context).smallRadius,
                  ),
                  child: SizedBox(
                    height: 32,
                    child: Center(
                      child: Text(
                        label(value),
                        style: TextStyle(
                          fontSize: 13,
                          color: value == selected
                              ? accent
                              : dimTextColor(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MetaField extends StatelessWidget {
  const MetaField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = '',
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color dim = dimTextColor(context);
    return Material(
      color: wellColor(theme),
      borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.centerLeft,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: dim)),
              Text(
                value ?? placeholder,
                style: TextStyle(
                  fontSize: 16,
                  color: value == null ? dim : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool isMetaKey(String term, Set<String> keys) {
  final meta = splitMeta(term);
  return meta != null && keys.contains(meta.name);
}

String? metaValue(QueryFieldController controller, String key) => controller
    .terms
    .map(splitMeta)
    .where((e) => e?.name == key)
    .firstOrNull
    ?.value;

class MetaChoices<T> extends StatelessWidget {
  const MetaChoices({
    super.key,
    required this.label,
    required this.options,
    required this.name,
    required this.selected,
    required this.onPick,
    this.any = 'Any',
  });

  final String label;
  final List<T> options;
  final String Function(T option) name;
  final T? selected;
  final ValueChanged<T?> onPick;
  final String? any;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      MetaLabel(label),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          if (any case final String any?)
            MetaOption(
              label: any,
              selected: selected == null,
              onTap: () => onPick(null),
            ),
          for (final T option in options)
            MetaOption(
              label: name(option),
              selected: option == selected,
              onTap: () => onPick(option),
            ),
        ],
      ),
    ],
  );
}
