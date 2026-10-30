import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PostGridSkeleton extends StatelessWidget {
  const PostGridSkeleton({super.key});

  static List<double> masonry(List<double> ratios, double width, double fill) {
    final List<double> heights = [];
    double total = 0;
    while (total < fill) {
      final double height = width * ratios[heights.length % ratios.length];
      heights.add(height);
      total += height;
    }
    return heights;
  }

  static const List<List<double>> ratios = [
    [1.25, 1.1, 1.15, 1.3],
    [1.0, 1.35, 1.05, 1.1],
  ];

  static Color color(ThemeData theme) =>
      theme.colorScheme.onSurface.withValues(alpha: 0.05);

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TileLayoutData? layout = TileLayout.maybeOf(context);
    final int columns = layout?.crossAxisCount ?? 2;
    final EdgeInsetsGeometry margin =
        theme.cardTheme.margin ?? const EdgeInsets.all(4);
    final double screen = MediaQuery.sizeOf(context).height;
    Widget tile(double height) => Padding(
      padding: margin,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color(theme),
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        ),
      ),
    );
    return SizedBox(
      height: screen,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth / columns;
          final EdgeInsets inset = margin.resolve(Directionality.of(context));
          final double inner = width - inset.horizontal;
          if (layout?.stagger != GridQuilt.vertical) {
            final double height =
                width * (layout?.tileHeightFactor ?? 1) - inset.vertical;
            return ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: Column(
                  children: [
                    for (
                      int row = 0;
                      row * (height + inset.vertical) < screen;
                      row++
                    )
                      Row(
                        children: [
                          for (int column = 0; column < columns; column++)
                            Expanded(child: tile(height)),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int column = 0; column < columns; column++)
                    Expanded(
                      child: Column(
                        children: [
                          for (final double height in masonry(
                            ratios[column % ratios.length],
                            inner,
                            screen,
                          ))
                            tile(height),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class PostFeedSkeleton extends StatelessWidget {
  const PostFeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final Color color = PostGridSkeleton.color(Theme.of(context));
    final double screen = MediaQuery.sizeOf(context).height;
    return SizedBox(
      height: screen,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double image = (constraints.maxWidth - 16) * 0.9;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int item = 0; item * image < screen; item++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: image,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(
                                AppStyle.of(context).smallRadius,
                              ),
                            ),
                          ),
                          Container(
                            width: 120,
                            height: 12,
                            margin: const EdgeInsets.fromLTRB(16, 13, 16, 7),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(
                                AppStyle.of(context).markRadius,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
