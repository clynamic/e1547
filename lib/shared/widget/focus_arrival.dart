import 'package:flutter/widgets.dart';

mixin FocusOnArrival<T extends StatefulWidget> on State<T> {
  FocusNode get arrivalFocus;

  bool _arrived = false;

  void _focus() {
    if (mounted) arrivalFocus.requestFocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrived) return;
    _arrived = true;
    final Animation<double>? animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focus());
      return;
    }
    void arrive(AnimationStatus status) {
      if (!status.isCompleted) return;
      animation.removeStatusListener(arrive);
      _focus();
    }

    animation.addStatusListener(arrive);
  }
}
