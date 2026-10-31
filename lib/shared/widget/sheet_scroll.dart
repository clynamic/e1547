import 'dart:math';

import 'package:flutter/material.dart';

const double sheetCloseVelocity = 700;
const double sheetCloseShare = 0.5;

class SheetScroll extends StatefulWidget {
  const SheetScroll({super.key, required this.child});

  final Widget child;

  @override
  State<SheetScroll> createState() => _SheetScrollState();
}

class _SheetScrollState extends State<SheetScroll> {
  bool fromEdge = false;

  late final SheetDrag drag = SheetDrag(
    fromEdge: () => fromEdge,
    sheet: () => context
        .findAncestorWidgetOfExactType<BottomSheet>()
        ?.animationController,
    extent: () =>
        (context.findAncestorStateOfType<State<BottomSheet>>()?.context ??
                context)
            .size
            ?.height ??
        0,
  );

  bool _onStart(ScrollStartNotification notification) {
    if (notification.dragDetails != null) {
      fromEdge =
          notification.metrics.pixels <= notification.metrics.minScrollExtent;
    }
    return false;
  }

  bool _onEnd(ScrollEndNotification notification) {
    final AnimationController? sheet = drag.sheet();
    if (sheet == null || !drag.lowered) return false;
    final double velocity =
        notification.dragDetails?.velocity.pixelsPerSecond.dy ?? 0;
    if (velocity > sheetCloseVelocity || sheet.value < sheetCloseShare) {
      Navigator.of(context).maybePop();
    } else {
      sheet.forward();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final ScrollBehavior behavior = ScrollConfiguration.of(context);
    return NotificationListener<ScrollStartNotification>(
      onNotification: _onStart,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: _onEnd,
        child: ScrollConfiguration(
          behavior: behavior.copyWith(
            physics: SheetScrollPhysics(
              drag: drag,
            ).applyTo(behavior.getScrollPhysics(context)),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class SheetDrag {
  const SheetDrag({
    required this.sheet,
    required this.extent,
    required this.fromEdge,
  });

  final AnimationController? Function() sheet;
  final double Function() extent;
  final bool Function() fromEdge;

  bool get lowered => (sheet()?.value ?? 1) < 1;

  double get offset => (1 - (sheet()?.value ?? 1)) * extent();

  void push(double delta) {
    final AnimationController? controller = sheet();
    final double height = extent();
    if (controller == null || height <= 0) return;
    controller.value -= delta / height;
  }
}

class SheetScrollPhysics extends ScrollPhysics {
  const SheetScrollPhysics({required this.drag, super.parent});

  final SheetDrag drag;

  @override
  SheetScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SheetScrollPhysics(drag: drag, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (drag.lowered) return null;
    return super.createBallisticSimulation(position, velocity);
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (position.axis != Axis.vertical) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    if (offset > 0 &&
        position.pixels <= position.minScrollExtent &&
        drag.fromEdge()) {
      drag.push(offset);
      return 0;
    }
    if (offset < 0 && drag.lowered) {
      final double taken = min(drag.offset, -offset);
      drag.push(-taken);
      final double rest = offset + taken;
      if (rest == 0) return 0;
      return super.applyPhysicsToUserOffset(position, rest);
    }
    return super.applyPhysicsToUserOffset(position, offset);
  }
}
