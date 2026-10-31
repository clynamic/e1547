import 'dart:async';
import 'package:e1547/app/app.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ShellController extends ChangeNotifier {
  ShellTab _tab = ShellTab.browse;

  ShellTab get tab => _tab;

  final Map<ShellTab, GlobalKey<NavigatorState>> _navigators = {
    for (final ShellTab tab in ShellTab.values) tab: GlobalKey(),
  };

  GlobalKey<NavigatorState> navigatorOf(ShellTab tab) => _navigators[tab]!;

  NavigatorState? get navigator => navigatorOf(_tab).currentState;

  void select(ShellTab tab) {
    if (_tab == tab) return;
    _tab = tab;
    notifyListeners();
  }

  Future<NavigatorState?> reset(ShellTab tab) async {
    select(tab);
    if (navigatorOf(tab).currentState == null) {
      await WidgetsBinding.instance.endOfFrame;
    }
    final NavigatorState? navigator = navigatorOf(tab).currentState;
    if (navigator == null || !navigator.mounted) return null;
    Navigator.of(
      navigator.context,
      rootNavigator: true,
    ).popUntil((route) => route.isFirst);
    navigator.popUntil((route) => route.isFirst);
    return navigator;
  }
}

class ShellProvider extends ChangeNotifierProvider<ShellController> {
  ShellProvider({super.key, super.child})
    : super(create: (context) => ShellController());
}

Widget shellRoot(BuildContext context, ShellTab tab) => tab.build(context);

Route<void> shellRoute(RouteSettings settings) => PageRouteBuilder<void>(
  settings: settings,
  pageBuilder: (context, animation, secondaryAnimation) => const AppShell(),
);

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.root = shellRoot});

  final Widget Function(BuildContext context, ShellTab tab) root;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final NavBarVisibility visibility = NavBarVisibility(
    height: navBarHeight + navBarBottomMargin,
  );
  final Map<ShellTab, NavBarCover> covers = {};

  NavBarCover coversOf(ShellTab tab) =>
      covers.putIfAbsent(tab, NavBarCover.new);
  final Set<ShellTab> visited = {};
  final Map<ShellTab, ScrollController> scrolls = {};
  final Map<ShellTab, NavBarReselectController> reselects = {};
  final Map<ShellTab, NavBarDocks> docks = {};

  NavBarDocks docksOf(ShellTab tab) => docks.putIfAbsent(
    tab,
    () => NavBarDocks(
      dockSpace: navBarDockHeight + 1,
      fullSpace: navBarFullHeight - navBarHeight,
    ),
  );

  ScrollController scrollOf(ShellTab tab) =>
      scrolls.putIfAbsent(tab, ScrollController.new);

  NavBarReselectController reselectOf(ShellTab tab) =>
      reselects.putIfAbsent(tab, NavBarReselectController.new);

  @override
  void dispose() {
    for (final ScrollController controller in scrolls.values) {
      controller.dispose();
    }
    for (final NavBarDocks value in docks.values) {
      value.dispose();
    }
    visibility.dispose();
    for (final NavBarCover value in covers.values) {
      value.dispose();
    }
    super.dispose();
  }

  void _go(ShellController shell, ShellTab tab) {
    visibility.show();
    if (tab != shell.tab) {
      shell.select(tab);
      return;
    }
    final NavigatorState? navigator = shell.navigatorOf(tab).currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    final ScrollController scroll = scrollOf(tab);
    if (scroll.positions.length == 1) {
      final ScrollPosition listing = scroll.positions.first;
      if (listing.pixels > listing.minScrollExtent) {
        unawaited(
          listing.animateTo(
            listing.minScrollExtent,
            duration: longDuration,
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
    unawaited(reselectOf(tab).reselect());
  }

  Future<void> _back(ShellController shell) async {
    final NavigatorState? navigator = shell.navigator;
    if (navigator != null && await navigator.maybePop()) return;
    if (shell.tab != ShellTab.browse) {
      shell.select(ShellTab.browse);
      return;
    }
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ShellController shell = context.watch<ShellController>();
    visited.add(shell.tab);
    final NavBarDocks active = docksOf(shell.tab);
    final NavBarCover cover = coversOf(shell.tab);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back(shell);
      },
      child: ListenableBuilder(
        listenable: active,
        builder: (context, child) {
          final WidgetBuilder? dock = active.current;
          final bool full = active.full;
          if (visibility.pinned != full) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => visibility.pinned = full,
            );
          }
          const double space = navBarHeight + navBarBottomMargin;
          visibility.height =
              navBarBottomMargin +
              (full
                  ? navBarFullHeight
                  : navBarHeight + (dock == null ? 0 : navBarDockHeight + 1)) +
              MediaQuery.viewPaddingOf(context).bottom +
              navBarShadowSpace;
          return Stack(
            children: [
              Positioned.fill(
                child: NavBarPadding(space: space, child: child!),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ListenableBuilder(
                  listenable: cover,
                  builder: (context, child) {
                    final double coverage = cover.coverage;
                    if (coverage >= 1) return const SizedBox.shrink();
                    return FractionalTranslation(
                      translation: Offset(
                        0,
                        1.4 * Curves.easeInOut.transform(coverage),
                      ),
                      child: IgnorePointer(
                        ignoring: coverage > 0,
                        child: child,
                      ),
                    );
                  },
                  child: NavBarSlide(
                    controller: visibility,
                    child: NavBar(
                      selected: shell.tab,
                      dock: dock == null
                          ? null
                          : (context) => ListenableBuilder(
                              listenable: active.content,
                              builder: (context, _) =>
                                  active.current?.call(context) ??
                                  const SizedBox(),
                            ),
                      full: full,
                      onGo: (tab) => _go(shell, tab),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: NavBarScrollListener(
          controller: visibility,
          cover: cover,
          child: Builder(
            builder: (context) => NavBarVisibilityScope(
              visibility: visibility,
              child: AnimatedIndexedStack(
                index: shell.tab.index,
                children: [
                  for (final ShellTab tab in ShellTab.values)
                    if (visited.contains(tab))
                      ShellNavigator(
                        navigatorKey: shell.navigatorOf(tab),
                        scroll: scrollOf(tab),
                        reselect: reselectOf(tab),
                        docks: docksOf(tab),
                        cover: coversOf(tab),
                        active: tab == shell.tab,
                        builder: (context) => widget.root(context, tab),
                      )
                    else
                      const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
