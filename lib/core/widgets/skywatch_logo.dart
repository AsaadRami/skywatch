import 'package:flutter/material.dart';

import 'package:skywatch/app/theme/app_colors.dart';

class SkyWatchLogo extends StatelessWidget {
  const SkyWatchLogo({super.key, this.size = 96, this.showGlow = true});
  final double size;
  final bool showGlow;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _VectorMark(showGlow));
}

class _VectorMark extends CustomPainter {
  const _VectorMark(this.orbit);
  final bool orbit;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final pen = Paint()..color = AppColors.accent;
    if (orbit) {
      pen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      for (final r in [38.0, 48.0]) {
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(50, 50), radius: r),
          -.25,
          4.92,
          false,
          pen..color = AppColors.accent.withValues(alpha: r == 38 ? .42 : .18),
        );
      }
      canvas.drawCircle(
        const Offset(12, 50),
        3,
        pen..style = PaintingStyle.fill,
      );
      canvas.translate(7, 7);
      canvas.scale(.86);
    }
    canvas.drawPath(
      Path()
        ..moveTo(96, 4)
        ..lineTo(62, 94)
        ..lineTo(46, 56)
        ..close(),
      pen..color = AppColors.accent,
    );
    canvas.drawPath(
      Path()
        ..moveTo(87, 3)
        ..lineTo(38, 50)
        ..lineTo(3, 37)
        ..close(),
      pen..color = Colors.white,
    );
    canvas.drawPath(
      Path()
        ..moveTo(35, 60)
        ..lineTo(41, 73)
        ..lineTo(13, 89)
        ..close(),
      pen..color = AppColors.accent,
    );
  }

  @override
  bool shouldRepaint(_VectorMark oldDelegate) => orbit != oldDelegate.orbit;
}
