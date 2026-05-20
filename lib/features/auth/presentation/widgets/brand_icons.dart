import 'package:flutter/material.dart';

/// A custom painted widget that renders the official multicolor Google "G" logo.
class GoogleIcon extends StatelessWidget {
  final double size;

  const GoogleIcon({super.key, this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleIconPainter(),
      ),
    );
  }
}

class _GoogleIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final Paint paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Red Top Sector
    paint.color = const Color(0xFFEA4335);
    final Path redPath = Path()
      ..moveTo(12.0, 5.04)
      ..cubicTo(13.83, 5.04, 15.47, 5.67, 16.76, 6.9)
      ..lineTo(20.32, 3.34)
      ..cubicTo(18.15, 1.48, 15.3, 0.5, 12.0, 0.5)
      ..cubicTo(7.36, 0.5, 3.32, 3.17, 1.34, 7.08)
      ..lineTo(5.48, 10.29)
      ..cubicTo(6.46, 7.36, 9.2, 5.04, 12.0, 5.04)
      ..close();
    canvas.drawPath(redPath, paint);

    // Yellow Left Sector
    paint.color = const Color(0xFFFBBC05);
    final Path yellowPath = Path()
      ..moveTo(1.34, 7.08)
      ..cubicTo(0.5, 8.76, 0.0, 10.59, 0.0, 12.5)
      ..cubicTo(0.0, 14.41, 0.5, 16.24, 1.34, 17.92)
      ..lineTo(5.48, 14.71)
      ..cubicTo(5.28, 14.0, 5.16, 13.23, 5.16, 12.5)
      ..cubicTo(5.16, 11.77, 5.28, 11.0, 5.48, 10.29)
      ..lineTo(1.34, 7.08)
      ..close();
    canvas.drawPath(yellowPath, paint);

    // Green Bottom Sector
    paint.color = const Color(0xFF34A853);
    final Path greenPath = Path()
      ..moveTo(12.0, 18.96)
      ..cubicTo(9.2, 18.96, 6.46, 16.64, 5.48, 13.71)
      ..lineTo(1.34, 16.92)
      ..cubicTo(3.32, 20.83, 7.36, 23.5, 12.0, 23.5)
      ..cubicTo(15.14, 23.5, 18.07, 22.41, 20.24, 20.52)
      ..lineTo(16.36, 17.51)
      ..cubicTo(15.16, 18.32, 13.6, 18.96, 12.0, 18.96)
      ..close();
    canvas.drawPath(greenPath, paint);

    // Blue Right & Bar Sector
    paint.color = const Color(0xFF4285F4);
    final Path bluePath = Path()
      ..moveTo(23.49, 12.27)
      ..cubicTo(23.49, 11.43, 23.42, 10.61, 23.27, 9.82)
      ..lineTo(12.0, 9.82)
      ..lineTo(12.0, 14.46)
      ..lineTo(18.45, 14.46)
      ..cubicTo(18.17, 15.93, 17.34, 17.18, 16.1, 18.02)
      ..lineTo(19.98, 21.03)
      ..cubicTo(22.24, 18.94, 23.49, 15.94, 23.49, 12.27)
      ..close();
    canvas.drawPath(bluePath, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A custom painted widget that renders the official Facebook logo (blue circle with white "f").
class FacebookIcon extends StatelessWidget {
  final double size;

  const FacebookIcon({super.key, this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _FacebookIconPainter(),
      ),
    );
  }
}

class _FacebookIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final Paint paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Draw Facebook Blue Circle (#1877F2)
    paint.color = const Color(0xFF1877F2);
    canvas.drawCircle(const Offset(12.0, 12.0), 12.0, paint);

    // Draw White Facebook "f" logo
    paint.color = Colors.white;
    final Path fPath = Path()
      ..moveTo(14.25, 24.0)
      ..lineTo(14.25, 14.75)
      ..lineTo(17.36, 14.75)
      ..lineTo(17.83, 11.14)
      ..lineTo(14.25, 11.14)
      ..lineTo(14.25, 8.84)
      ..cubicTo(14.25, 7.79, 14.54, 7.08, 16.04, 7.08)
      ..lineTo(17.96, 7.08)
      ..lineTo(17.96, 3.85)
      ..cubicTo(17.63, 3.81, 16.49, 3.71, 15.16, 3.71)
      ..cubicTo(12.39, 3.71, 10.5, 5.4, 10.5, 8.5)
      ..lineTo(10.5, 11.14)
      ..lineTo(7.38, 11.14)
      ..lineTo(7.38, 14.75)
      ..lineTo(10.5, 14.75)
      ..lineTo(10.5, 24.0)
      ..lineTo(14.25, 24.0)
      ..close();
    canvas.drawPath(fPath, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
