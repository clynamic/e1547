import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

enum Handedness {
  left,
  right;

  String get title => switch (this) {
    Handedness.right => 'Right hand',
    Handedness.left => 'Left hand',
  };

  HorizontalDirection get side => switch (this) {
    Handedness.right => HorizontalDirection.right,
    Handedness.left => HorizontalDirection.left,
  };

  FloatingActionButtonLocation get floatingActionButtonLocation =>
      switch (this) {
        Handedness.right => FloatingActionButtonLocation.endFloat,
        Handedness.left => FloatingActionButtonLocation.startFloat,
      };

  static Handedness of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_HandednessProvider>()
          ?.notifier
          ?.value ??
      Handedness.right;
}

class HandednessScope extends StatelessWidget {
  const HandednessScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _HandednessProvider(
    notifier: context.watch<Settings>().handedness,
    child: child,
  );
}

class _HandednessProvider extends InheritedNotifier<ValueNotifier<Handedness>> {
  const _HandednessProvider({required super.notifier, required super.child});
}
