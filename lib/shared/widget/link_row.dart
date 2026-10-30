import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      16,
      MediaQuery.paddingOf(context).top + 20,
      16,
      4,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
        ),
        if (subtitle case final subtitle?)
          Text(subtitle, style: TextStyle(color: dimTextColor(context))),
      ],
    ),
  );
}

class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor,
    this.iconSize = 24,
    this.subtitle,
    this.loading = false,
    this.badge,
    this.chevron = false,
    this.below,
    this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final Color? iconColor;
  final double iconSize;
  final Widget title;
  final String? subtitle;
  final bool loading;
  final String? badge;
  final bool chevron;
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
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, chevron ? 8 : 16, 8),
              child: Row(
                spacing: 16,
                children: [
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
