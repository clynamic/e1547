import 'package:e1547/app/app.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double navBarHeight = 52;

const double navBarMargin = 12;

const double navBarBottomMargin = 16;

const double navBarDockHeight = 56;

const double navBarFadeHeight = 64;

const double navBarFullHeight = 64;

double navBarSpace({required bool docked}) =>
    navBarHeight + navBarBottomMargin + (docked ? navBarDockHeight + 1 : 0);

class NavBar extends StatelessWidget {
  const NavBar({
    super.key,
    required this.selected,
    required this.onGo,
    this.dock,
    this.full = false,
  });

  final ShellTab selected;
  final ValueChanged<ShellTab> onGo;
  final WidgetBuilder? dock;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: navBarFadeHeight + MediaQuery.viewPaddingOf(context).bottom,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.scaffoldBackgroundColor.withValues(alpha: 0),
                    theme.scaffoldBackgroundColor.withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              navBarMargin,
              0,
              navBarMargin,
              navBarBottomMargin,
            ),
            child: Material(
              color: theme.cardColor,
              elevation: 8,
              shadowColor: Colors.black,
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).largeRadius,
              ),
              clipBehavior: Clip.antiAlias,
              child: AnimatedSize(
                duration: defaultAnimationDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.bottomCenter,
                child: full && dock != null
                    ? SizedBox(
                        width: double.infinity,
                        height: navBarFullHeight,
                        child: Builder(builder: dock!),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedSize(
                            duration: defaultAnimationDuration,
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.bottomCenter,
                            child: dock != null
                                ? Column(
                                    children: [
                                      SizedBox(
                                        height: navBarDockHeight,
                                        child: Builder(builder: dock!),
                                      ),
                                      Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.07),
                                      ),
                                    ],
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                          SizedBox(
                            height: navBarHeight,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final ShellTab tab in ShellTab.values)
                                  Expanded(
                                    child: NavBarTab(
                                      tab: tab,
                                      chosen: tab == selected,
                                      onTap: () => onGo(tab),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class NavBarTab extends StatelessWidget {
  const NavBarTab({
    super.key,
    required this.tab,
    required this.chosen,
    required this.onTap,
  });

  final ShellTab tab;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color tint = chosen
        ? theme.colorScheme.primary
        : dimTextColor(context);
    return Tooltip(
      message: tab.label,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(tab.icon, color: tint, size: 26),
            if (chosen)
              Positioned(
                bottom: 4,
                child: Container(
                  width: 20,
                  height: 3,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(
                      AppStyle.of(context).markRadius,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
