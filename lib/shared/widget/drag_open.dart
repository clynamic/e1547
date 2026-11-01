import 'dart:math';

import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

const double dragOpenFlingVelocity = 300;
const double dragOpenShare = 0.3;

const SpringDescription dragOpenSpring = SpringDescription(
  mass: 1,
  stiffness: 500,
  damping: 44.7213595500,
);

const Tolerance dragOpenTolerance = Tolerance(distance: 0.5, velocity: 10);

class DragToOpen extends StatefulWidget {
  const DragToOpen({super.key, required this.sheet, required this.child});

  final AppSheet<void> Function() sheet;
  final Widget child;

  @override
  State<DragToOpen> createState() => _DragToOpenState();
}

class _DragToOpenState extends State<DragToOpen> with TickerProviderStateMixin {
  final GlobalKey _content = GlobalKey();
  final ValueNotifier<double> _top = ValueNotifier(0);
  late final AnimationController _settle;
  AppSheet<void>? _sheet;
  OverlayEntry? _entry;
  double _grab = 0;
  double _start = 0;
  bool? _opening;

  double get _bottom {
    final MediaQueryData media = MediaQuery.of(context);
    return media.size.height - _sheet!.padding(media).bottom;
  }

  double get _height =>
      (_content.currentContext?.findRenderObject() as RenderBox?)
          ?.size
          .height ??
      0;

  void _update(DragUpdateDetails details) {
    if (_entry == null) {
      if ((details.primaryDelta ?? 0) >= 0) return;
      final RenderBox dock = context.findRenderObject()! as RenderBox;
      final double dockTop = dock.localToGlobal(Offset.zero).dy;
      _sheet = widget.sheet();
      _grab = details.globalPosition.dy - dockTop;
      _start = dockTop;
      _top.value = dockTop;
      _entry = OverlayEntry(
        builder: (context) => _SheetStretch(
          sheet: _sheet!,
          top: _top,
          content: _content,
          onTouch: _finish,
        ),
      );
      Overlay.of(context, rootOverlay: true).insert(_entry!);
    }
    final double top = details.globalPosition.dy - _grab;
    final double height = _height;
    _top.value = height > 0 ? max(_bottom - height, top) : top;
  }

  void _end(double velocity) {
    if (_entry == null) return;
    final double height = _height;
    if (height <= 0) {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          if (mounted) _end(velocity);
        })
        ..scheduleFrame();
      return;
    }
    final double rest = _bottom - height;
    final double grown = _start <= rest
        ? 1
        : (_start - _top.value) / (_start - rest);
    final bool open =
        velocity < -dragOpenFlingVelocity || grown > dragOpenShare;
    _opening = open;
    _settle.value = _top.value;
    _settle
        .animateWith(
          SpringSimulation(
            dragOpenSpring,
            _top.value,
            open ? rest : _bottom,
            velocity,
            tolerance: dragOpenTolerance,
          ),
        )
        .whenCompleteOrCancel(() {
          if (mounted) _finish();
        });
  }

  void _finish() {
    final bool? opening = _opening;
    if (opening == null) return;
    _opening = null;
    _settle.stop();
    if (opening) {
      _handOver();
    } else {
      _remove();
    }
  }

  void _handOver() {
    final AnimationController transition = AnimationController(
      vsync: this,
      duration: standardDuration,
      value: 1,
    );
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(_sheet!.route(context, transition: transition)).whenComplete(() {
      if (transition.isDismissed) {
        transition.dispose();
        return;
      }
      void release(AnimationStatus status) {
        if (!status.isDismissed) return;
        transition.removeStatusListener(release);
        transition.dispose();
      }

      transition.addStatusListener(release);
    });
    _remove();
  }

  void _remove() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _sheet = null;
  }

  @override
  void initState() {
    super.initState();
    _settle = AnimationController.unbounded(vsync: this)
      ..addListener(() => _top.value = _settle.value);
  }

  @override
  void dispose() {
    _remove();
    _settle.dispose();
    _top.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragUpdate: _update,
    onVerticalDragEnd: (details) => _end(details.primaryVelocity ?? 0),
    onVerticalDragCancel: () => _end(0),
    child: widget.child,
  );
}

class _SheetStretch extends StatelessWidget {
  const _SheetStretch({
    required this.sheet,
    required this.top,
    required this.content,
    required this.onTouch,
  });

  final AppSheet<void> sheet;
  final ValueNotifier<double> top;
  final GlobalKey content;
  final VoidCallback onTouch;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final EdgeInsets padding = sheet.padding(media);
    final double bottom = media.size.height - padding.bottom;
    final double room = bottom - padding.top;
    final Widget body = ExcludeFocus(
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeBottom: true,
        child: KeyedSubtree(
          key: content,
          child: Builder(builder: sheet.builder),
        ),
      ),
    );
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onTouch(),
      child: IgnorePointer(
        child: ValueListenableBuilder<double>(
          valueListenable: top,
          builder: (context, top, child) {
            final double full =
                (content.currentContext?.findRenderObject() as RenderBox?)
                    ?.size
                    .height ??
                room;
            final double height = (bottom - top).clamp(0, min(full, room));
            final double shown = full <= 0 ? 0 : height / full;
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black54.withValues(
                      alpha: Colors.black54.a * shown,
                    ),
                  ),
                ),
                Positioned(
                  left: padding.left,
                  right: padding.right,
                  bottom: padding.bottom,
                  height: height,
                  child: sheet.decorate(
                    context,
                    ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.bottomCenter,
                        minHeight: 0,
                        maxHeight: room,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          child: body,
        ),
      ),
    );
  }
}
