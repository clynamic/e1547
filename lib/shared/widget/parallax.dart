import 'dart:math';

import 'package:flutter/material.dart';

const double parallaxFactor = 0.5;

class Parallax extends StatelessWidget {
  const Parallax({
    super.key,
    required this.scroll,
    required this.child,
    this.factor = parallaxFactor,
  });

  final ScrollController scroll;
  final Widget child;
  final double factor;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: ListenableBuilder(
      listenable: scroll,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          scroll.hasClients ? max(0, scroll.offset) * factor : 0,
        ),
        child: child,
      ),
      child: child,
    ),
  );
}
