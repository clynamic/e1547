import 'package:flutter/widgets.dart';

mixin FocusOnArrival<T extends StatefulWidget> on State<T> {
  FocusNode get arrivalFocus;

  bool _arrived = false;

  void _focus() {
    if (mounted) arrivalFocus.requestFocus();
  }

  void _await() {
    if (!mounted) return;
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    if (route?.offstage ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _await());
      return;
    }
    final Animation<double>? animation = route?.animation;
    if (animation == null || animation.isCompleted) {
      _focus();
      return;
    }
    void arrive(AnimationStatus status) {
      if (!status.isCompleted) return;
      animation.removeStatusListener(arrive);
      _focus();
    }

    animation.addStatusListener(arrive);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrived) return;
    _arrived = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _await());
  }
}
