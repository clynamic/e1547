import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double highTextOpacity = 0.87;
const double mediumTextOpacity = 0.6;
const double lowTextOpacity = 0.38;

const BoxShadow floatingShadow = BoxShadow(
  color: Color(0x99000000),
  blurRadius: 14,
  offset: Offset(0, 4),
);

const Duration quickDuration = Duration(milliseconds: 150);
const Duration standardDuration = Duration(milliseconds: 250);
const Duration longDuration = Duration(milliseconds: 350);

TextStyle capsLabelStyle(BuildContext context) => TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  letterSpacing: 0.4,
  color: dimTextColor(context),
);
