import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double orderSegmentsExtent = 64;

class OrderPicking extends ValueNotifier<bool> {
  OrderPicking() : super(false);
}

class OrderSegments<T> extends StatelessWidget {
  const OrderSegments({
    super.key,
    required this.values,
    required this.label,
    required this.order,
    required this.onPick,
  });

  final List<T> values;
  final String Function(T value) label;
  final T order;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppStyle.of(context).well,
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            spacing: 4,
            children: [
              for (final T value in values)
                Expanded(
                  child: Material(
                    color: value == order
                        ? theme.colorScheme.primary.withValues(alpha: 0.16)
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
                        height: 40,
                        child: Center(
                          child: Text(
                            label(value),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: value == order
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              color: value == order
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface.withValues(
                                      alpha: 0.7,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SliverOrderSegments<T> extends StatefulWidget {
  const SliverOrderSegments({
    super.key,
    required this.open,
    required this.values,
    required this.label,
    required this.order,
    required this.onPick,
  });

  final bool open;
  final List<T> values;
  final String Function(T value) label;
  final T order;
  final ValueChanged<T> onPick;

  @override
  State<SliverOrderSegments<T>> createState() => _SliverOrderSegmentsState<T>();
}

class _SliverOrderSegmentsState<T> extends State<SliverOrderSegments<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController unfold = AnimationController(
    vsync: this,
    duration: defaultAnimationDuration,
    value: widget.open ? 1 : 0,
  );

  @override
  void didUpdateWidget(covariant SliverOrderSegments<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != oldWidget.open) {
      if (widget.open) {
        unfold.forward();
      } else {
        unfold.reverse();
      }
    }
  }

  @override
  void dispose() {
    unfold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: unfold,
    builder: (context, child) => SliverPersistentHeader(
      pinned: true,
      delegate: _OrderSegmentsDelegate(
        extent:
            Curves.easeOutCubic.transform(unfold.value) * orderSegmentsExtent,
        child: child!,
      ),
    ),
    child: OrderSegments<T>(
      values: widget.values,
      label: widget.label,
      order: widget.order,
      onPick: widget.onPick,
    ),
  );
}

class _OrderSegmentsDelegate extends SliverPersistentHeaderDelegate {
  _OrderSegmentsDelegate({required this.extent, required this.child});

  final double extent;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: ClipRect(
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minHeight: orderSegmentsExtent,
        maxHeight: orderSegmentsExtent,
        child: child,
      ),
    ),
  );

  @override
  bool shouldRebuild(covariant _OrderSegmentsDelegate oldDelegate) =>
      extent != oldDelegate.extent || child != oldDelegate.child;
}

class TitleAction extends StatelessWidget {
  const TitleAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailing,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: EdgeInsets.fromLTRB(12, 0, trailing == null ? 12 : 6, 0),
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [Text(label), ?trailing],
    ),
  );
}

class TitleOrderAction extends StatelessWidget {
  const TitleOrderAction({
    super.key,
    required this.label,
    required this.picking,
  });

  final String label;
  final OrderPicking picking;

  @override
  Widget build(BuildContext context) => TitleAction(
    label: label,
    trailing: Icon(
      picking.value ? Icons.arrow_drop_up : Icons.arrow_drop_down,
      size: 20,
      color: picking.value
          ? Theme.of(context).colorScheme.primary
          : dimTextColor(context),
    ),
    onPressed: () => picking.value = !picking.value,
  );
}
