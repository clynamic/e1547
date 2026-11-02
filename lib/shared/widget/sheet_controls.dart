import 'package:e1547/shared/shared.dart';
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
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        side: BorderSide(color: selected ? accent : Colors.transparent),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: label == null && count == null
                ? const EdgeInsets.symmetric(horizontal: 10)
                : const EdgeInsets.fromLTRB(10, 0, 12, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(icon, size: 18, color: selected ? accent : null),
                if (label != null)
                  Text(
                    label!,
                    style: TextStyle(
                      fontSize: 14,
                      color: selected ? accent : null,
                    ),
                  ),
                if (count != null)
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 14,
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
            color: selected ? theme.colorScheme.primary : dimTextColor(context),
          ),
        ),
      ),
    );
  }
}

class SheetSearchButton extends StatelessWidget {
  const SheetSearchButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox.square(
      dimension: 44,
      child: Material(
        color: theme.colorScheme.secondary,
        borderRadius: BorderRadius.circular(AppStyle.of(context).largeRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppStyle.of(context).largeRadius),
          child: Icon(Icons.check, color: theme.colorScheme.onSecondary),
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
    final Color dim = dimTextColor(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppStyle.of(context).line)),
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

class SheetAction extends StatelessWidget {
  const SheetAction({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 16,
          children: [
            Icon(icon, size: 22, color: color ?? dimTextColor(context)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 16, color: color)),
                  if (subtitle case final subtitle?)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: dimTextColor(context),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
