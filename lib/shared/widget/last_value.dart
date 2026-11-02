import 'package:flutter/widgets.dart';

class LastValue<T> extends StatefulWidget {
  const LastValue({super.key, required this.value, required this.builder});

  final T? value;
  final Widget Function(BuildContext context, T? value) builder;

  @override
  State<LastValue<T>> createState() => _LastValueState<T>();
}

class _LastValueState<T> extends State<LastValue<T>> {
  T? last;

  @override
  Widget build(BuildContext context) {
    last = widget.value ?? last;
    return widget.builder(context, last);
  }
}
