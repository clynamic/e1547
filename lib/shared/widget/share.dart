import 'package:flutter/widgets.dart';

/// Marker class for iPad share area, which requires a build context around it to be measured
class ShareAnchor extends Builder {
  const ShareAnchor({super.key, required super.builder});
}
