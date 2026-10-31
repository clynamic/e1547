import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.iconSize = 24,
    this.subtitle,
    this.loading = false,
    this.badge,
    this.chevron = false,
    this.trailing,
    this.minHeight = 60,
    this.below,
    this.onTap,
    this.onLongPress,
  });

  final IconData? icon;
  final Color? iconColor;
  final double iconSize;
  final Widget title;
  final String? subtitle;
  final bool loading;
  final String? badge;
  final bool chevron;
  final Widget? trailing;
  final double minHeight;
  final Widget? below;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: AppStyle.of(context).line)),
    ),
    child: InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, chevron ? 8 : 16, 8),
              child: Row(
                spacing: 16,
                children: [
                  if (icon case final icon?)
                    Icon(
                      icon,
                      size: iconSize,
                      color: iconColor ?? dimTextColor(context),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DefaultTextStyle.merge(
                          style: const TextStyle(fontSize: 16),
                          child: title,
                        ),
                        if (loading)
                          const SkeletonLine(fontSize: 13, widthFactor: 0.4)
                        else if (subtitle case final subtitle?)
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
                  if (badge case final badge?) NewBadge(label: badge),
                  ?trailing,
                  if (chevron)
                    SizedBox(
                      width: 32,
                      child: Icon(
                        Icons.chevron_right,
                        color: dimTextColor(context),
                      ),
                    ),
                ],
              ),
            ),
          ),
          ?below,
        ],
      ),
    ),
  );
}

class NewBadge extends StatelessWidget {
  const NewBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onPrimary,
        ),
      ),
    );
  }
}

class PillBadge extends StatelessWidget {
  const PillBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: primary,
        ),
      ),
    );
  }
}
