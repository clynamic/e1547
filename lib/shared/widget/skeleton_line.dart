import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const String loadingWords = 'Loading…';

class LoadingWords extends StatelessWidget {
  const LoadingWords({super.key, required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) => Text(
    loadingWords,
    maxLines: 1,
    style: TextStyle(fontSize: fontSize, color: dimTextColor(context)),
  );
}
