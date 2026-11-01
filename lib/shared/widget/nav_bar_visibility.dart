import 'dart:math';

import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double navBarRevealDistance = 24;
const double navBarRevealSlack = 8;
const Duration navBarSettleDuration = standardDuration;

class NavBarVisibility extends ChangeNotifier {
  NavBarVisibility({required double height}) : _height = height;

  double _height;

  double get height => _height;

  set height(double value) {
    if (value == _height) return;
    final bool gone = _hidden >= _height;
    _height = value;
    _hidden = gone ? value : _hidden.clamp(0, value);
  }

  double _hidden = 0;
  double _climb = 0;
  double _dip = 0;
  bool _settling = false;
  bool _pinned = false;

  bool get pinned => _pinned;

  set pinned(bool value) {
    if (value == _pinned) return;
    _pinned = value;
    if (value) show();
  }

  double get hidden => _hidden / height;

  double get offset => _hidden;

  bool get settling => _settling;

  void show() {
    _climb = 0;
    _move(0, settle: true);
  }

  void _move(double value, {required bool settle}) {
    value = value.clamp(0, height);
    if (value == _hidden && settle == _settling) return;
    _hidden = value;
    _settling = settle;
    notifyListeners();
  }

  void _settle() => _move(_hidden == 0 ? 0 : height, settle: true);

  bool absorb(ScrollNotification notification) {
    if (_pinned || notification.depth != 0) return false;
    final ScrollMetrics metrics = notification.metrics;
    if (metrics.axis != Axis.vertical) return false;
    if (!metrics.hasContentDimensions) return false;
    if (metrics.maxScrollExtent <= metrics.minScrollExtent ||
        metrics.pixels <= metrics.minScrollExtent) {
      if (notification is ScrollUpdateNotification ||
          notification is OverscrollNotification ||
          notification is ScrollEndNotification) {
        show();
      }
      return false;
    }
    if (notification is ScrollEndNotification) {
      _climb = 0;
      _dip = 0;
      _settle();
      return false;
    }
    if (notification is! ScrollUpdateNotification) return false;
    final double delta = notification.scrollDelta ?? 0;
    if (delta > 0) {
      _dip += delta;
      if (_dip <= navBarRevealSlack) return false;
      _climb = 0;
      _move(_hidden + min(delta, _dip - navBarRevealSlack), settle: false);
    } else if (delta < 0) {
      _dip = 0;
      if (_hidden == 0) return false;
      _climb -= delta;
      if (_climb >= navBarRevealDistance) show();
    }
    return false;
  }
}

class NavBarScrollListener extends StatelessWidget {
  const NavBarScrollListener({
    super.key,
    required this.controller,
    required this.child,
    this.cover,
  });

  final NavBarVisibility controller;
  final NavBarCover? cover;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (notification) =>
            !(cover?.covered ?? false) && controller.absorb(notification),
        child: child,
      );
}

class NavBarSlide extends StatelessWidget {
  const NavBarSlide({super.key, required this.controller, required this.child});

  final NavBarVisibility controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, child) => TweenAnimationBuilder<double>(
      tween: Tween(end: controller.offset),
      duration: controller.settling ? navBarSettleDuration : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, offset, child) =>
          Transform.translate(offset: Offset(0, offset), child: child),
      child: IgnorePointer(ignoring: controller.hidden >= 1, child: child),
    ),
    child: child,
  );
}

class NavBarFollow extends StatelessWidget {
  const NavBarFollow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final NavBarVisibility? visibility = NavBarVisibilityScope.maybeOf(context);
    final double space = NavBarInset.of(context);
    if (visibility == null || space == 0) return child;
    return ListenableBuilder(
      listenable: visibility,
      builder: (context, child) => TweenAnimationBuilder<double>(
        tween: Tween(end: min(visibility.offset, space)),
        duration: visibility.settling ? navBarSettleDuration : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, offset, child) =>
            Transform.translate(offset: Offset(0, offset), child: child),
        child: child,
      ),
      child: child,
    );
  }
}

class NavBarVisibilityScope extends InheritedWidget {
  const NavBarVisibilityScope({
    super.key,
    required this.visibility,
    required super.child,
  });

  final NavBarVisibility visibility;

  static NavBarVisibility? maybeOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<NavBarVisibilityScope>()
      ?.visibility;

  @override
  bool updateShouldNotify(NavBarVisibilityScope oldWidget) =>
      oldWidget.visibility != visibility;
}
