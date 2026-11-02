import 'dart:math' as math;
import 'dart:ui';

import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double largeTitleShare = 0.4;
const double largeTitleBarHeight = 56;
const double largeTitleFootHeight = 48;
const double largeTitleBarFontSize = 20;
const double largeTitleExpandedFontSize = 34;
const double largeTitleBackSpace = 56;
const double largeTitleMarkSize = 80;
const double largeTitleBarMarkSize = 28;
const double largeTitleMarkGap = 12;
const double largeTitleBarMarkGap = 10;

const int largeTitleMaxLines = 2;

const TextStyle largeTitleOpenStyle = TextStyle(
  fontSize: largeTitleExpandedFontSize,
  height: 40 / largeTitleExpandedFontSize,
  fontWeight: FontWeight.w400,
);

bool largeTitleWraps(BuildContext context, String title, double width) {
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: title,
      style: DefaultTextStyle.of(context).style.merge(largeTitleOpenStyle),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout(maxWidth: width);
  final bool wraps = painter.didExceedMaxLines;
  painter.dispose();
  return wraps;
}

double largeTitleScale(double collapsed) => lerpDouble(
  largeTitleExpandedFontSize / largeTitleBarFontSize,
  1,
  collapsed,
)!;

class LargeTitleScrollView extends StatelessWidget {
  const LargeTitleScrollView({
    super.key,
    required this.title,
    required this.slivers,
    this.subtitle,
    this.mark,
    this.background,
    this.actions = const [],
    this.onRefresh,
    this.onTitleTap,
  });

  final String title;
  final Widget? subtitle;
  final Widget? mark;
  final Widget? background;
  final List<Widget> actions;
  final List<Widget> slivers;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onTitleTap;

  @override
  Widget build(BuildContext context) {
    final _LargeTitleDelegate header = _LargeTitleDelegate(
      top: MediaQuery.paddingOf(context).top,
      expanded: largeTitleExpanded(context),
      title: title,
      subtitle: subtitle,
      mark: mark,
      background: background,
      back: ModalRoute.of(context)?.impliesAppBarDismissal ?? false,
      actions: actions,
      onTitleTap: onTitleTap,
    );
    return CustomScrollView(
      primary: true,
      physics: LargeTitleSnapPhysics(
        range: () => largeTitleRange(context),
        parent: onRefresh == null ? null : refreshPhysics,
      ),
      slivers: [
        if (onRefresh case final onRefresh?)
          SliverHexagonRefresh(onRefresh: onRefresh, pinned: header)
        else
          SliverPersistentHeader(pinned: true, delegate: header),
        ...slivers,
        SliverCollapseRoom(range: largeTitleRange(context)),
      ],
    );
  }
}

double largeTitleExpanded(BuildContext context) =>
    MediaQuery.sizeOf(context).height * largeTitleShare;

double largeTitleRange(BuildContext context) =>
    largeTitleExpanded(context) -
    largeTitleBarHeight -
    MediaQuery.paddingOf(context).top;

final SpringDescription largeTitleSnapSpring =
    SpringDescription.withDampingRatio(mass: 1, stiffness: 600);

class LargeTitleSnapPhysics extends ScrollPhysics {
  const LargeTitleSnapPhysics({required this.range, super.parent});

  final ValueGetter<double> range;

  @override
  LargeTitleSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      LargeTitleSnapPhysics(range: range, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final Simulation? free = super.createBallisticSimulation(
      position,
      velocity,
    );
    final double rest = free?.x(double.infinity) ?? position.pixels;
    final double range = this.range();
    if (rest <= 0 || rest >= range) return free;
    return ScrollSpringSimulation(
      largeTitleSnapSpring,
      position.pixels,
      rest < range / 2 ? 0 : range,
      velocity,
      tolerance: toleranceFor(position),
    );
  }
}

class _LargeTitleDelegate extends SliverPersistentHeaderDelegate {
  _LargeTitleDelegate({
    required this.top,
    required this.expanded,
    required this.title,
    required this.subtitle,
    required this.mark,
    required this.background,
    required this.back,
    required this.actions,
    required this.onTitleTap,
  });

  final double top;
  final double expanded;
  final String title;
  final Widget? subtitle;
  final Widget? mark;
  final Widget? background;
  final bool back;
  final List<Widget> actions;
  final VoidCallback? onTitleTap;

  @override
  double get maxExtent => expanded;

  @override
  double get minExtent => top + largeTitleBarHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => _title(context, shrinkOffset);

  Widget _arrive(Widget child) =>
      background == null ? child : ArrivalFade(child: child);

  Widget _tap(Widget child) => switch (onTitleTap) {
    final onTitleTap? => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTitleTap,
      child: child,
    ),
    null => child,
  };

  Widget _title(BuildContext context, double shrinkOffset) {
    final ThemeData theme = Theme.of(context);
    final double range = maxExtent - minExtent;
    final double collapsed = range <= 0
        ? 1
        : (shrinkOffset / range).clamp(0, 1);
    final bool wraps = largeTitleWraps(
      context,
      title,
      MediaQuery.sizeOf(context).width - 48,
    );
    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppStyle.of(
                context,
              ).line.withValues(alpha: AppStyle.of(context).line.a * collapsed),
            ),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (background case final background?)
              Opacity(
                opacity: 1 - collapsed,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRect(child: background),
                    ArrivalFade(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              theme.scaffoldBackgroundColor.withValues(
                                alpha: 0.35,
                              ),
                              theme.scaffoldBackgroundColor.withValues(
                                alpha: 0.92,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            CustomMultiChildLayout(
              delegate: _LargeTitleLayout(
                wraps: wraps,
                collapsed: collapsed,
                shrink: shrinkOffset,
                top: top,
                expanded: maxExtent,
                leading: back ? largeTitleBackSpace : 16,
              ),
              children: [
                if (wraps)
                  LayoutId(
                    id: _LargeTitleSlot.open,
                    child: _arrive(
                      Opacity(
                        opacity: (1 - collapsed * 2).clamp(0, 1),
                        child: _tap(
                          Text(
                            title,
                            maxLines: largeTitleMaxLines,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: largeTitleOpenStyle,
                          ),
                        ),
                      ),
                    ),
                  ),
                LayoutId(
                  id: _LargeTitleSlot.title,
                  child: _arrive(
                    Transform.scale(
                      scale: wraps ? 1 : largeTitleScale(collapsed),
                      alignment: Alignment.topLeft,
                      child: Opacity(
                        opacity: wraps ? (collapsed * 2 - 1).clamp(0, 1) : 1,
                        child: _tap(
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: largeTitleBarFontSize,
                              fontWeight: FontWeight.lerp(
                                FontWeight.w400,
                                FontWeight.w500,
                                collapsed,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (mark case final mark?)
                  LayoutId(
                    id: _LargeTitleSlot.mark,
                    child: _arrive(
                      Transform.scale(
                        scale: lerpDouble(
                          1,
                          largeTitleBarMarkSize / largeTitleMarkSize,
                          collapsed,
                        ),
                        alignment: Alignment.topLeft,
                        child: _tap(
                          SizedBox.square(
                            dimension: largeTitleMarkSize,
                            child: mark,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (subtitle case final subtitle?)
                  LayoutId(
                    id: _LargeTitleSlot.subtitle,
                    child: _arrive(
                      Opacity(
                        opacity: (1 - collapsed * 5).clamp(0, 1),
                        child: DefaultTextStyle.merge(
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 21 / 15,
                            color: dimTextColor(context),
                          ),
                          child: subtitle,
                        ),
                      ),
                    ),
                  ),
                LayoutId(
                  id: _LargeTitleSlot.row,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Skeleton.keep(
                      child: Row(children: [if (back) const BackButton()]),
                    ),
                  ),
                ),
                LayoutId(
                  id: _LargeTitleSlot.actions,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Skeleton.keep(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: actions,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _LargeTitleDelegate oldDelegate) => true;
}

enum _LargeTitleSlot { mark, open, title, subtitle, row, actions }

class _LargeTitleLayout extends MultiChildLayoutDelegate {
  _LargeTitleLayout({
    required this.wraps,
    required this.collapsed,
    required this.shrink,
    required this.top,
    required this.expanded,
    required this.leading,
  });

  final bool wraps;
  final double collapsed;
  final double shrink;
  final double top;
  final double expanded;
  final double leading;

  @override
  void performLayout(Size size) {
    final double width = size.width;
    final double wide = largeTitleScale(0);
    final double scale = largeTitleScale(collapsed);
    final Size actions = layoutChild(
      _LargeTitleSlot.actions,
      BoxConstraints(
        maxWidth: width,
        minHeight: largeTitleFootHeight,
        maxHeight: largeTitleFootHeight,
      ),
    );
    final double start =
        leading +
        (hasChild(_LargeTitleSlot.mark)
            ? largeTitleBarMarkSize + largeTitleBarMarkGap
            : 0);
    final double beside = math.max(
      0,
      width - start - (actions.width > 0 ? actions.width + 8 : 16),
    );
    final Size title = layoutChild(
      _LargeTitleSlot.title,
      BoxConstraints(
        maxWidth: wraps ? beside : math.min((width - 48) / wide, beside),
      ),
    );
    final Size open = wraps
        ? layoutChild(
            _LargeTitleSlot.open,
            BoxConstraints(maxWidth: width - 48),
          )
        : Size(title.width * wide, title.height * wide);
    final Size subtitle = hasChild(_LargeTitleSlot.subtitle)
        ? layoutChild(
            _LargeTitleSlot.subtitle,
            BoxConstraints(maxWidth: width - 48),
          )
        : Size.zero;
    final Size row = layoutChild(
      _LargeTitleSlot.row,
      BoxConstraints.tightFor(width: width, height: largeTitleFootHeight),
    );
    final bool marked = hasChild(_LargeTitleSlot.mark);
    if (marked) {
      layoutChild(
        _LargeTitleSlot.mark,
        BoxConstraints.tight(const Size.square(largeTitleMarkSize)),
      );
    }
    final double markSpace = marked
        ? largeTitleMarkSize + largeTitleMarkGap
        : 0;
    final double zoneTop = top + 24;
    final double zoneBottom = expanded - largeTitleFootHeight;
    final double pair =
        markSpace +
        open.height +
        (subtitle.height > 0 ? 8 + subtitle.height : 0);
    final double pairTop = (zoneTop + zoneBottom) / 2 - pair / 2 - shrink;
    final double barCenter = size.height - largeTitleBarHeight / 2;
    if (marked) {
      final Offset markOpen = Offset((width - largeTitleMarkSize) / 2, pairTop);
      final Offset markClosed = Offset(
        leading,
        barCenter - largeTitleBarMarkSize / 2,
      );
      positionChild(
        _LargeTitleSlot.mark,
        Offset.lerp(markOpen, markClosed, collapsed)!,
      );
    }
    final Offset opened = Offset((width - open.width) / 2, pairTop + markSpace);
    if (wraps) positionChild(_LargeTitleSlot.open, opened);
    final Offset closed = Offset(
      leading + (marked ? largeTitleBarMarkSize + largeTitleBarMarkGap : 0),
      barCenter - title.height / 2,
    );
    positionChild(
      _LargeTitleSlot.title,
      wraps ? closed : Offset.lerp(opened, closed, collapsed)!,
    );
    if (hasChild(_LargeTitleSlot.subtitle)) {
      positionChild(
        _LargeTitleSlot.subtitle,
        Offset(
          (width - subtitle.width) / 2,
          pairTop +
              markSpace +
              (wraps ? open.height : title.height * scale) +
              8,
        ),
      );
    }
    final double rowTop =
        size.height -
        row.height -
        collapsed * (largeTitleBarHeight - largeTitleFootHeight) / 2;
    positionChild(_LargeTitleSlot.row, Offset(0, rowTop));
    positionChild(
      _LargeTitleSlot.actions,
      Offset(width - actions.width, rowTop),
    );
  }

  @override
  bool shouldRelayout(_LargeTitleLayout oldDelegate) =>
      wraps != oldDelegate.wraps ||
      collapsed != oldDelegate.collapsed ||
      shrink != oldDelegate.shrink ||
      top != oldDelegate.top ||
      expanded != oldDelegate.expanded ||
      leading != oldDelegate.leading;
}

class SliverCollapseRoom extends StatelessWidget {
  const SliverCollapseRoom({super.key, required this.range});

  final double range;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final double overflow =
          constraints.precedingScrollExtent -
          constraints.viewportMainAxisExtent;
      return SliverToBoxAdapter(
        child: SizedBox(
          height: overflow > 0 && overflow < range ? range - overflow : 0,
        ),
      );
    },
  );
}
