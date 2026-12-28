import 'package:material_ui/material_ui.dart';

/// Width of the grey line around the chip and the items of the shared list
const double sharedListOutlineWidth = 2;

/// The light grey which outlines the chip of the shared list and its items in
/// other lists: a darker one in the light theme, so that it stands out from the
/// background
Color sharedListColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFBDBDBD)
        : const Color(0xFF9E9E9E);

/// Draws a solid outline with rounded corners over the edge of a widget
class SharedListOutlinePainter extends CustomPainter {
  static const double _inset = 1.5;
  static const double _radius = 12;

  final Color color;

  const SharedListOutlinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(_inset),
        const Radius.circular(_radius),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = sharedListOutlineWidth,
    );
  }

  @override
  bool shouldRepaint(SharedListOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}
