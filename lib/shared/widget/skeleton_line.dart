import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class SkeletonLine extends StatelessWidget {
  const SkeletonLine({
    super.key,
    required this.fontSize,
    required this.widthFactor,
  });

  final double fontSize;
  final double widthFactor;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.centerLeft,
    children: [
      Text(' ', style: TextStyle(fontSize: fontSize)),
      FractionallySizedBox(
        widthFactor: widthFactor,
        child: Container(
          height: fontSize * 0.75,
          decoration: BoxDecoration(
            color: AppStyle.of(context).skeleton,
            borderRadius: BorderRadius.circular(
              AppStyle.of(context).markRadius,
            ),
          ),
        ),
      ),
    ],
  );
}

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
