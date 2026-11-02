import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class ResultsMessage extends StatelessWidget {
  const ResultsMessage({
    super.key,
    required this.title,
    this.icon,
    this.body,
    this.details = const [],
    this.action,
  });

  final Widget? icon;
  final String title;
  final String? body;
  final List<Widget> details;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          ?icon,
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
          ),
          if (body case final body?)
            Text(
              body,
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: dimTextColor(context),
              ),
            ),
          ...details,
          ?action,
        ],
      ),
    );
  }
}

class ResultsButton extends StatelessWidget {
  const ResultsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return Material(
      color: filled ? accent : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        side: filled ? BorderSide.none : BorderSide(color: accent),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: EdgeInsets.fromLTRB(icon == null ? 16 : 12, 0, 16, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                if (icon case final icon?)
                  Icon(
                    icon,
                    size: 18,
                    color: filled ? theme.colorScheme.onPrimary : accent,
                  ),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: filled ? theme.colorScheme.onPrimary : accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
