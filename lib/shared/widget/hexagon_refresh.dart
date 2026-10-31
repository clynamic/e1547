import 'dart:async';
import 'dart:math';

import 'package:e1547/shared/shared.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';

const ScrollPhysics refreshPhysics = AlwaysScrollableScrollPhysics(
  parent: BouncingScrollPhysics(),
);

typedef SliverTop = List<Widget> Function(Future<void> Function()? onRefresh);

typedef RefreshNoteBuilder =
    Widget Function(BuildContext context, VoidCallback refresh);

class RefreshNoteController extends ValueNotifier<RefreshNoteBuilder?> {
  RefreshNoteController() : super(null);
}

const Duration refreshNoteDuration = Duration(milliseconds: 1500);

const double hexagonRefreshTrigger = 64;

const double hexagonRefreshExtent = 64;

const double hexagonRefreshSize = 40;

class SliverHexagonRefresh extends StatefulWidget {
  const SliverHexagonRefresh({
    super.key,
    required this.onRefresh,
    this.header,
    this.headerExtent = 0,
    this.pinned,
  });

  final Future<void> Function() onRefresh;
  final Widget? header;
  final double? headerExtent;
  final SliverPersistentHeaderDelegate? pinned;

  @override
  State<SliverHexagonRefresh> createState() => _SliverHexagonRefreshState();
}

class _SliverHexagonRefreshState extends State<SliverHexagonRefresh>
    with SingleTickerProviderStateMixin {
  late final AnimationController hold = AnimationController(
    vsync: this,
    duration: standardDuration,
  );
  bool refreshing = false;
  bool armed = false;
  bool fromEdge = false;
  double? measured;

  void _onHeaderSize(Size size) {
    if (!mounted || size.height == measured) return;
    setState(() => measured = size.height);
  }

  int pointers = 0;
  RefreshNoteBuilder? note;
  Timer? noteTimer;
  ScrollPosition? position;
  RefreshDisplay? display;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final RefreshDisplay? shown = RefreshShortcuts.displayOf(context);
    if (shown != display) {
      _release();
      display = shown?..handler = _refresh;
    }
    final ScrollPosition? next = Scrollable.maybeOf(context)?.position;
    if (next == position) return;
    position?.removeListener(_onScroll);
    position = next?..addListener(_onScroll);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _release();
    position?.removeListener(_onScroll);
    noteTimer?.cancel();
    hold.dispose();
    super.dispose();
  }

  void _release() {
    if (display?.handler == _refresh) display?.handler = null;
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      if (pointers == 0) {
        final ScrollPosition? position = this.position;
        final bool edge =
            position != null && position.pixels <= position.minScrollExtent;
        if (edge != fromEdge && mounted) setState(() => fromEdge = edge);
      }
      pointers++;
      if (note != null) _closeNote();
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      pointers = max(0, pointers - 1);
      if (pointers == 0 && armed) {
        armed = false;
        WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
      }
    }
  }

  void _closeNote() {
    noteTimer?.cancel();
    if (!mounted || note == null) return;
    setState(() => note = null);
    hold.reverse();
  }

  void _onScroll() {
    final ScrollPosition? position = this.position;
    if (position == null || refreshing || pointers == 0 || !fromEdge) return;
    armed = position.minScrollExtent - position.pixels >= hexagonRefreshTrigger;
  }

  Future<void> _refresh() async {
    if (refreshing || !mounted) return;
    final RefreshNoteController? notes = context.read<RefreshNoteController?>();
    notes?.value = null;
    noteTimer?.cancel();
    setState(() {
      refreshing = true;
      note = null;
    });
    hold.forward();
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        final RefreshNoteBuilder? next = notes?.value;
        setState(() {
          refreshing = false;
          note = next;
        });
        if (next == null) {
          hold.reverse();
        } else {
          noteTimer = Timer(refreshNoteDuration, _closeNote);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: hold,
    builder: (context, child) => SliverPersistentHeader(
      pinned: widget.pinned != null,
      delegate: _HexagonHeaderDelegate(
        extent: widget.headerExtent ?? measured ?? 0,
        pinned: widget.pinned,
        held: Curves.easeOutCubic.transform(hold.value) * hexagonRefreshExtent,
        header: switch (widget.header) {
          final Widget header when widget.headerExtent == null => SizeReporter(
            onSize: _onHeaderSize,
            child: header,
          ),
          final header => header,
        },
        refreshing: refreshing,
        pulling: fromEdge || refreshing,
        note: switch (note) {
          final RefreshNoteBuilder note => note(context, _refresh),
          null => null,
        },
      ),
    ),
  );
}

class _HexagonHeaderDelegate extends SliverPersistentHeaderDelegate {
  _HexagonHeaderDelegate({
    required this.extent,
    required this.pinned,
    required this.held,
    required this.header,
    required this.refreshing,
    required this.pulling,
    required this.note,
  });

  final double extent;
  final SliverPersistentHeaderDelegate? pinned;
  final double held;
  final Widget? header;
  final bool refreshing;
  final bool pulling;
  final Widget? note;

  @override
  double get minExtent => (pinned?.minExtent ?? extent) + held;

  @override
  double get maxExtent => (pinned?.maxExtent ?? extent) + held;

  @override
  OverScrollHeaderStretchConfiguration get stretchConfiguration =>
      OverScrollHeaderStretchConfiguration();

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final double pull = (constraints.maxHeight - maxExtent).clamp(
        0,
        double.infinity,
      );
      final double space = pull + held;
      final double height = constraints.maxHeight - space;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            key: const ValueKey('header'),
            top: 0,
            left: 0,
            right: 0,
            height: height,
            child: switch (pinned) {
              final pinned? => pinned.build(
                context,
                shrinkOffset.clamp(0, pinned.maxExtent - pinned.minExtent),
                overlapsContent,
              ),
              null => OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: header ?? const SizedBox.shrink(),
              ),
            },
          ),
          if (note != null && space > 0)
            Positioned(
              left: 0,
              right: 0,
              top: height,
              height: space,
              child: ClipRect(child: Center(child: note)),
            )
          else if (space > 0 && (pulling || held > 0))
            Positioned(
              left: 0,
              right: 0,
              bottom: max(0, (space - hexagonRefreshSize) / 2),
              child: Center(
                child: HexagonalLoadingIndicator(
                  state: refreshing
                      ? HexagonState.loading
                      : pull >= hexagonRefreshTrigger
                      ? HexagonState.armed
                      : HexagonState.tracing,
                  progress: (pull / hexagonRefreshTrigger).clamp(0, 1),
                ),
              ),
            ),
        ],
      );
    },
  );

  @override
  bool shouldRebuild(covariant _HexagonHeaderDelegate oldDelegate) => true;
}
