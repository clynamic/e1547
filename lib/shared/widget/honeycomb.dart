import 'dart:ui' as ui;

import 'package:flutter/material.dart';

typedef HoneycombPatch = ({Alignment center, double radius, double strength});

class Honeycomb extends StatefulWidget {
  const Honeycomb({super.key, this.patches = const [], this.child});

  final List<HoneycombPatch> patches;
  final Widget? child;

  @override
  State<Honeycomb> createState() => _HoneycombState();
}

class _HoneycombState extends State<Honeycomb> {
  ui.Image? _image;
  Object? _baked;

  ui.Image _bake(Size size, double ratio, HoneycombPainter painter) {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder)..scale(ratio), size);
    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = picture.toImageSync(
      (size.width * ratio).ceil(),
      (size.height * ratio).ceil(),
    );
    picture.dispose();
    return image;
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final Size size = constraints.biggest;
        final HoneycombPainter painter = HoneycombPainter(
          line: scheme.onSurface.withValues(alpha: 0.07),
          glow: scheme.primary,
          patches: widget.patches,
        );
        final Object baked = (
          size,
          ratio,
          painter.line,
          painter.glow,
          widget.patches,
        );
        if (baked != _baked && !size.isEmpty && size.isFinite) {
          _image?.dispose();
          _image = _bake(size, ratio, painter);
          _baked = baked;
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            RawImage(
              image: _image,
              scale: ratio,
              fit: BoxFit.none,
              alignment: Alignment.topLeft,
            ),
            ?widget.child,
          ],
        );
      },
    );
  }
}

class HoneycombPainter extends CustomPainter {
  HoneycombPainter({
    required this.line,
    required this.glow,
    required this.patches,
  });

  final Color line;
  final Color glow;
  final List<HoneycombPatch> patches;

  static const double cellWidth = 28;
  static const double cellHeight = 50;

  Path _cells(Size size) {
    final Path path = Path();
    for (double y = 0; y < size.height; y += cellHeight) {
      for (double x = 0; x < size.width; x += cellWidth) {
        path
          ..moveTo(x + 14, y + 33)
          ..lineTo(x, y + 25)
          ..lineTo(x, y + 8)
          ..lineTo(x + 14, y)
          ..lineTo(x + 28, y + 8)
          ..lineTo(x + 28, y + 25)
          ..lineTo(x + 14, y + 33)
          ..lineTo(x + 14, y + 50);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Path cells = _cells(size);
    canvas.drawPath(
      cells,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = line,
    );
    if (patches.isEmpty) return;
    final Rect bounds = Offset.zero & size;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = glow;
    void lit(Paint layer) {
      canvas
        ..saveLayer(bounds, layer)
        ..drawPath(cells, stroke)
        ..saveLayer(bounds, Paint()..blendMode = BlendMode.dstIn);
      for (final HoneycombPatch patch in patches) {
        final Offset center = patch.center.alongSize(size);
        canvas.drawCircle(
          center,
          patch.radius,
          Paint()
            ..shader = ui.Gradient.radial(center, patch.radius, [
              Colors.black.withValues(alpha: patch.strength),
              Colors.black.withValues(alpha: 0),
            ]),
        );
      }
      canvas
        ..restore()
        ..restore();
    }

    lit(
      Paint()
        ..color = Colors.black.withValues(alpha: 0.9)
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
    );
    lit(Paint()..color = Colors.black.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(covariant HoneycombPainter oldDelegate) =>
      oldDelegate.line != line ||
      oldDelegate.glow != glow ||
      oldDelegate.patches != patches;
}
