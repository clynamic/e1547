import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class ArrivalFade extends StatefulWidget {
  const ArrivalFade({super.key, required this.child});

  final Widget child;

  @override
  State<ArrivalFade> createState() => _ArrivalFadeState();
}

class _ArrivalFadeState extends State<ArrivalFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController fade = AnimationController(
    vsync: this,
    duration: standardDuration,
  );
  late final Animation<double> opacity = CurvedAnimation(
    parent: fade,
    curve: Curves.easeOut,
  );
  Animation<double>? route;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.forward) fade.value = 0;
    if (status.isCompleted) fade.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Animation<double>? next = ModalRoute.of(context)?.animation;
    if (next == route) return;
    route?.removeStatusListener(_onStatus);
    route = next?..addStatusListener(_onStatus);
    if (next == null || next.isCompleted) fade.value = 1;
  }

  @override
  void dispose() {
    route?.removeStatusListener(_onStatus);
    fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: opacity, child: widget.child);
}
