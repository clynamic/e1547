import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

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
