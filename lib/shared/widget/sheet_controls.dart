import 'package:flutter/material.dart';

class SheetButton extends StatelessWidget {
  const SheetButton({
    super.key,
    required this.color,
    required this.onTap,
    required this.icon,
    required this.tooltip,
    this.label,
    this.count,
    this.selected = false,
  });

  final Color color;
  final VoidCallback onTap;
  final IconData icon;
  final String tooltip;
  final String? label;
  final int? count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final Widget button = Material(
      color: selected ? accent.withValues(alpha: 0.16) : color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: selected ? accent : Colors.transparent),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 32,
          child: Padding(
            padding: label == null && count == null
                ? const EdgeInsets.symmetric(horizontal: 8)
                : const EdgeInsets.fromLTRB(8, 0, 10, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(icon, size: 16, color: selected ? accent : null),
                if (label != null)
                  Text(
                    label!,
                    style: TextStyle(
                      fontSize: 13,
                      color: selected ? accent : null,
                    ),
                  ),
                if (count != null)
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (label != null) return button;
    return Tooltip(message: tooltip, child: button);
  }
}

class SearchSheetTab extends StatelessWidget {
  const SearchSheetTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              width: 2,
              color: selected ? theme.colorScheme.primary : Colors.transparent,
            ),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

class SheetSearchButton extends StatelessWidget {
  const SheetSearchButton({
    super.key,
    required this.typing,
    required this.onTap,
  });

  final bool typing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox.square(
      dimension: typing ? 44 : 48,
      child: Material(
        color: theme.colorScheme.secondary,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Icon(Icons.search, color: theme.colorScheme.onSecondary),
        ),
      ),
    );
  }
}

class SheetLink extends StatelessWidget {
  const SheetLink({
    super.key,
    required this.label,
    required this.onTap,
    this.padding = const EdgeInsets.fromLTRB(14, 0, 8, 0),
  });

  final String label;
  final VoidCallback onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class SheetEntry extends StatelessWidget {
  const SheetEntry({
    super.key,
    required this.icon,
    required this.child,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Widget child;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color dim = theme.colorScheme.onSurface.withValues(alpha: 0.45);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
            ),
          ),
        ),
        child: Row(
          spacing: 12,
          children: [
            Icon(icon, size: 20, color: dim),
            Expanded(child: child),
            if (trailing != null)
              DefaultTextStyle.merge(
                style: TextStyle(fontSize: 12, color: dim),
                child: trailing!,
              ),
          ],
        ),
      ),
    );
  }
}
