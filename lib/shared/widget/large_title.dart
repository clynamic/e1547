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
  });

  final String title;
  final Widget? subtitle;
  final Widget? mark;
  final Widget? background;
  final List<Widget> actions;
  final List<Widget> slivers;
  final Future<void> Function()? onRefresh;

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
  });

  final double top;
  final double expanded;
  final String title;
  final Widget? subtitle;
  final Widget? mark;
  final Widget? background;
  final bool back;
  final List<Widget> actions;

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

  Widget _title(BuildContext context, double shrinkOffset) {
    final ThemeData theme = Theme.of(context);
    final double range = maxExtent - minExtent;
    final double collapsed = range <= 0
        ? 1
        : (shrinkOffset / range).clamp(0, 1);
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
                    DecoratedBox(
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
                  ],
                ),
              ),
            CustomMultiChildLayout(
              delegate: _LargeTitleLayout(
                collapsed: collapsed,
                shrink: shrinkOffset,
                top: top,
                expanded: maxExtent,
                leading: back ? largeTitleBackSpace : 16,
              ),
              children: [
                LayoutId(
                  id: _LargeTitleSlot.title,
                  child: Transform.scale(
                    scale: largeTitleScale(collapsed),
                    alignment: Alignment.topLeft,
                    child: Text(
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
                if (mark case final mark?)
                  LayoutId(
                    id: _LargeTitleSlot.mark,
                    child: Transform.scale(
                      scale: lerpDouble(
                        1,
                        largeTitleBarMarkSize / largeTitleMarkSize,
                        collapsed,
                      ),
                      alignment: Alignment.topLeft,
                      child: SizedBox.square(
                        dimension: largeTitleMarkSize,
                        child: mark,
                      ),
                    ),
                  ),
                if (subtitle case final subtitle?)
                  LayoutId(
                    id: _LargeTitleSlot.subtitle,
                    child: Opacity(
                      opacity: (1 - collapsed * 2).clamp(0, 1),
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
                LayoutId(
                  id: _LargeTitleSlot.row,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        if (back) const BackButton(),
                        const Spacer(),
                        ...actions,
                      ],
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

enum _LargeTitleSlot { mark, title, subtitle, row }

class _LargeTitleLayout extends MultiChildLayoutDelegate {
  _LargeTitleLayout({
    required this.collapsed,
    required this.shrink,
    required this.top,
    required this.expanded,
    required this.leading,
  });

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
    final Size title = layoutChild(
      _LargeTitleSlot.title,
      BoxConstraints(maxWidth: (width - 48) / wide),
    );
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
        title.height * wide +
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
    final Offset open = Offset(
      (width - title.width * wide) / 2,
      pairTop + markSpace,
    );
    final Offset closed = Offset(
      leading + (marked ? largeTitleBarMarkSize + largeTitleBarMarkGap : 0),
      barCenter - title.height / 2,
    );
    positionChild(_LargeTitleSlot.title, Offset.lerp(open, closed, collapsed)!);
    if (hasChild(_LargeTitleSlot.subtitle)) {
      positionChild(
        _LargeTitleSlot.subtitle,
        Offset(
          (width - subtitle.width) / 2,
          pairTop + markSpace + title.height * scale + 8,
        ),
      );
    }
    positionChild(
      _LargeTitleSlot.row,
      Offset(
        0,
        size.height -
            row.height -
            collapsed * (largeTitleBarHeight - largeTitleFootHeight) / 2,
      ),
    );
  }

  @override
  bool shouldRelayout(_LargeTitleLayout oldDelegate) =>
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
