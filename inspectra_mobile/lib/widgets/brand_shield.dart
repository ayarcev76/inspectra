import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Логотип-щит «Инспектра» (синий градиентный щит с белой галочкой) —
/// единый с логотипом веб-интерфейса.
class BrandShield extends StatelessWidget {
  const BrandShield({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppTheme.bannerGradient,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.30),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.10),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.16),
      child: CustomPaint(
        painter: _ShieldPainter(color: Colors.white),
      ),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  _ShieldPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Контур щита.
    final shield = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..lineTo(w * 0.90, h * 0.22)
      ..lineTo(w * 0.90, h * 0.52)
      ..cubicTo(w * 0.90, h * 0.80, w * 0.70, h * 0.92, w * 0.50, h * 0.98)
      ..cubicTo(w * 0.30, h * 0.92, w * 0.10, h * 0.80, w * 0.10, h * 0.52)
      ..lineTo(w * 0.10, h * 0.22)
      ..close();
    canvas.drawPath(shield, paint);

    // Галочка.
    final check = Path()
      ..moveTo(w * 0.30, h * 0.52)
      ..lineTo(w * 0.44, h * 0.66)
      ..lineTo(w * 0.72, h * 0.36);
    canvas.drawPath(check, paint);
  }

  @override
  bool shouldRepaint(covariant _ShieldPainter oldDelegate) =>
      oldDelegate.color != color;
}