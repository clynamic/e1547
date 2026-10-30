import 'dart:ui';

import 'package:flutter/material.dart';

class AppStyle extends ThemeExtension<AppStyle> {
  const AppStyle({
    required this.outline,
    required this.line,
    required this.well,
    required this.skeleton,
    required this.markRadius,
    required this.smallRadius,
    required this.largeRadius,
  });

  factory AppStyle.from(ThemeData theme) => AppStyle(
    outline: theme.colorScheme.onSurface.withValues(alpha: 0.3),
    line: theme.colorScheme.onSurface.withValues(alpha: 0.08),
    well: Color.alphaBlend(
      theme.colorScheme.onSurface.withValues(alpha: 0.05),
      theme.cardColor,
    ),
    skeleton: theme.colorScheme.onSurface.withValues(alpha: 0.05),
    markRadius: 2,
    smallRadius: 4,
    largeRadius: 8,
  );

  factory AppStyle.of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.extension<AppStyle>() ?? AppStyle.from(theme);
  }

  final Color outline;
  final Color line;
  final Color well;
  final Color skeleton;
  final double markRadius;
  final double smallRadius;
  final double largeRadius;

  @override
  AppStyle copyWith({
    Color? outline,
    Color? line,
    Color? well,
    Color? skeleton,
    double? markRadius,
    double? smallRadius,
    double? largeRadius,
  }) => AppStyle(
    outline: outline ?? this.outline,
    line: line ?? this.line,
    well: well ?? this.well,
    skeleton: skeleton ?? this.skeleton,
    markRadius: markRadius ?? this.markRadius,
    smallRadius: smallRadius ?? this.smallRadius,
    largeRadius: largeRadius ?? this.largeRadius,
  );

  @override
  AppStyle lerp(AppStyle? other, double t) {
    if (other == null) return this;
    return AppStyle(
      outline: Color.lerp(outline, other.outline, t)!,
      line: Color.lerp(line, other.line, t)!,
      well: Color.lerp(well, other.well, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      markRadius: lerpDouble(markRadius, other.markRadius, t)!,
      smallRadius: lerpDouble(smallRadius, other.smallRadius, t)!,
      largeRadius: lerpDouble(largeRadius, other.largeRadius, t)!,
    );
  }
}
