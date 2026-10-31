import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

typedef _Dock = ({Route<Object?> route, WidgetBuilder builder, bool full});

class NavBarDocks extends NavigatorObserver with ChangeNotifier {
  NavBarDocks({this.dockSpace = 0, this.fullSpace = 0});

  final double dockSpace;
  final double fullSpace;

  final Map<Object, _Dock> _docks = {};
  final List<Route<Object?>> _pages = [];
  final Map<Route<Object?>, AnimationStatusListener> _settles = {};

  _Dock? _shown;

  WidgetBuilder? get current => _shown?.builder;

  bool get full => _shown?.full ?? false;

  final _DockContent _content = _DockContent();

  Listenable get content => _content;

  void dock(
    Object owner,
    Route<Object?> route,
    WidgetBuilder builder, {
    bool full = false,
  }) {
    _docks[owner] = (route: route, builder: builder, full: full);
    _update();
  }

  void undock(Object owner) {
    if (_docks.remove(owner) != null) _update();
  }

  double _shownOf(Route<Object?> route) =>
      route is ModalRoute ? route.animation?.value ?? 1 : 1;

  double _shareOf(Route<Object?> route) {
    final double shown = _shownOf(route);
    final int index = _pages.indexOf(route);
    if (index < 0 || index == _pages.length - 1) return shown;
    return shown * (1 - _shownOf(_pages[index + 1]));
  }

  void _update() {
    _Dock? best;
    double most = 0;
    for (final _Dock dock in _docks.values) {
      final double share = _shareOf(dock.route);
      if (share < 0.5) continue;
      if (best == null || share >= most) {
        best = dock;
        most = share;
      }
    }
    final _Dock? before = _shown;
    _shown = best;
    if ((best == null) != (before == null) || best?.full != before?.full) {
      _announce(notifyListeners);
    } else if (best?.builder != before?.builder) {
      _announce(_content.changed);
    }
  }

  void _track(Route<Object?> route, [int? index]) {
    if (route is! PageRoute) return;
    _pages.insert(index ?? _pages.length, route);
    final Animation<double>? animation = route.animation;
    if (animation == null) return;
    void settle(AnimationStatus status) {
      if (status.isDismissed && !route.isActive) _forget(route);
    }

    _settles[route] = settle;
    animation
      ..addListener(_update)
      ..addStatusListener(settle);
  }

  void _forget(Route<Object?> route) {
    if (!_pages.remove(route)) return;
    if (route is ModalRoute) {
      route.animation?.removeListener(_update);
      if (_settles.remove(route) case final settle?) {
        route.animation?.removeStatusListener(settle);
      }
    }
    _update();
  }

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) {
    _track(route);
    _update();
  }

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) {
    if (route is ModalRoute && !(route.animation?.isDismissed ?? true)) {
      return;
    }
    _forget(route);
  }

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) =>
      _forget(route);

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    final int index = oldRoute == null ? -1 : _pages.indexOf(oldRoute);
    if (oldRoute != null) _forget(oldRoute);
    if (newRoute != null) _track(newRoute, index < 0 ? null : index);
    _update();
  }

  void _announce(VoidCallback notify) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notify();
      });
      return;
    }
    notify();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    for (final Route<Object?> route in [..._pages]) {
      if (route is ModalRoute) {
        route.animation?.removeListener(_update);
        if (_settles[route] case final settle?) {
          route.animation?.removeStatusListener(settle);
        }
      }
    }
    _pages.clear();
    _settles.clear();
    _content.dispose();
    super.dispose();
  }
}

class _DockContent extends ChangeNotifier {
  void changed() => notifyListeners();
}

class NavBarDockScope extends InheritedWidget {
  const NavBarDockScope({super.key, required this.docks, required super.child});

  final NavBarDocks docks;

  static NavBarDocks? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NavBarDockScope>()?.docks;

  @override
  bool updateShouldNotify(NavBarDockScope oldWidget) =>
      oldWidget.docks != docks;
}

class NavBarDock extends StatefulWidget {
  const NavBarDock({
    super.key,
    required this.builder,
    required this.child,
    this.full = false,
  });

  final WidgetBuilder? builder;
  final Widget child;
  final bool full;

  @override
  State<NavBarDock> createState() => _NavBarDockState();
}

class _NavBarDockState extends State<NavBarDock> {
  NavBarDocks? _docks;
  ModalRoute<Object?>? _route;

  void _register() {
    final NavBarDocks? docks = _docks;
    final ModalRoute<Object?>? route = _route;
    final WidgetBuilder? builder = widget.builder;
    if (docks == null || route == null) return;
    if (builder == null) {
      docks.undock(this);
    } else {
      docks.dock(this, route, builder, full: widget.full);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _docks ??= NavBarDockScope.maybeOf(context);
    final ModalRoute<Object?>? now = ModalRoute.of(context);
    if (now == _route) return;
    _route = now;
    _register();
  }

  @override
  void didUpdateWidget(covariant NavBarDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.builder != widget.builder || oldWidget.full != widget.full) {
      _register();
    }
  }

  @override
  void dispose() {
    _docks?.undock(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final NavBarDocks? docks = _docks;
    final double space = docks == null || widget.builder == null
        ? 0
        : widget.full
        ? docks.fullSpace
        : docks.dockSpace;
    final MediaQueryData media = MediaQuery.of(context);
    return NavBarInset(
      space: NavBarInset.of(context) + space,
      child: MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(bottom: media.padding.bottom + space),
          viewPadding: media.viewPadding.copyWith(
            bottom: media.viewPadding.bottom + space,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
