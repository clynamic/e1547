import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class FloatingSheet extends StatelessWidget {
  const FloatingSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final MediaQueryData media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        0,
        12,
        16 + media.viewPadding.bottom + media.viewInsets.bottom,
      ),
      child: Material(
        color: theme.cardColor,
        elevation: 8,
        shadowColor: Colors.black,
        borderRadius: BorderRadius.circular(AppStyle.of(context).largeRadius),
        clipBehavior: Clip.antiAlias,
        child: MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: child,
        ),
      ),
    );
  }
}

class SheetGrip extends StatelessWidget {
  const SheetGrip({
    super.key,
    this.padding = const EdgeInsets.only(top: 8, bottom: 4),
  });

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: padding,
      child: Container(
        width: 32,
        height: 3,
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(AppStyle.of(context).markRadius),
        ),
      ),
    ),
  );
}
