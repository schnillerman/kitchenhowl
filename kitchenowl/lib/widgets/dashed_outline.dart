import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Fill of the chip of the shared list, lighter while it is not selected
const Color sharedListChipColor = Color(0xFFFFC107);

/// The amber which outlines the items of the shared list in other lists: a
/// darker one in the light theme, so that it stands out from the background
Color sharedListColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFFD54F)
        : const Color(0xFFC77700);

/// Draws a dashed outline with rounded corners over the edge of a widget
class DashedOutlinePainter extends CustomPainter {
  static const double _width = 2;
  static const double _inset = 1.5;
  static const double _radius = 12;
  static const double _dash = 6;
  static const double _gap = 4;

  final Color color;

  const DashedOutlinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(_inset),
        const Radius.circular(_radius),
      ));

    for (final metric in path.computeMetrics()) {
      for (double start = 0; start < metric.length; start += _dash + _gap) {
        canvas.drawPath(
          metric.extractPath(start, min(start + _dash, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(DashedOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}
