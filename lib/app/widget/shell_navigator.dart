import 'package:e1547/logs/logs.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ShellNavigator extends StatefulWidget {
  const ShellNavigator({
    super.key,
    required this.navigatorKey,
    required this.scroll,
    required this.reselect,
    required this.docks,
    required this.cover,
    required this.active,
    required this.builder,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final ScrollController scroll;
  final NavBarReselectController reselect;
  final NavBarDocks docks;
  final NavBarCover cover;
  final bool active;
  final WidgetBuilder builder;

  @override
  State<ShellNavigator> createState() => _ShellNavigatorState();
}

class _ShellNavigatorState extends State<ShellNavigator> {
  final AnyRouteObserver observer = AnyRouteObserver();
  final RouteLoggerObserver logger = RouteLoggerObserver();
  late final NavBarOverlayObserver overlays = NavBarOverlayObserver(
    widget.cover,
  );
  final HeroController heroes = MaterialApp.createMaterialHeroController();
  late final ShellPopGate gate = ShellPopGate(active: widget.active);

  @override
  void didUpdateWidget(covariant ShellNavigator oldWidget) {
    super.didUpdateWidget(oldWidget);
    gate.active = widget.active;
  }

  @override
  void dispose() {
    gate.dispose();
    heroes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Provider<AnyRouteObserver>.value(
    value: observer,
    child: NavBarCoverScope(
      cover: widget.cover,
      child: NavBarDockScope(
        docks: widget.docks,
        child: HeroControllerScope(
          controller: heroes,
          child: Navigator(
            key: widget.navigatorKey,
            observers: [observer, logger, overlays, gate, widget.docks],
            onGenerateRoute: (settings) => MaterialPageRoute(
              settings: settings,
              builder: (context) => NavBarReselect(
                controller: widget.reselect,
                child: PrimaryScrollController(
                  controller: widget.scroll,
                  automaticallyInheritForPlatforms: TargetPlatform.values
                      .toSet(),
                  child: widget.builder(context),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ShellPopGate extends NavigatorObserver implements PopEntry<Object?> {
  ShellPopGate({required bool active}) : _canPop = ValueNotifier(active);

  final ValueNotifier<bool> _canPop;

  bool get active => _canPop.value;

  set active(bool value) => _canPop.value = value;

  @override
  ValueListenable<bool> get canPopNotifier => _canPop;

  @override
  void onPopInvoked(bool didPop) {}

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {}

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is ModalRoute) route.registerPopEntry(this);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute is ModalRoute) oldRoute.unregisterPopEntry(this);
    if (newRoute is ModalRoute) newRoute.registerPopEntry(this);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is ModalRoute) route.unregisterPopEntry(this);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is ModalRoute) route.unregisterPopEntry(this);
  }

  void dispose() => _canPop.dispose();
}
