import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class Segments<T> extends StatelessWidget {
  const Segments({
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
        color: AppStyle.of(context).well,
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
