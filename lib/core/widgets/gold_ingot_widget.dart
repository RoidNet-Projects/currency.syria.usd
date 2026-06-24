import 'package:flutter/material.dart';

class GoldIngotWidget extends StatelessWidget {
  final double width;
  final double height;
  final int karat;

  const GoldIngotWidget({
    super.key,
    this.width = 100,
    this.height = 70,
    this.karat = 24,
  });

  String get caliberText {
    switch (karat) {
      case 24:
        return '999.9';
      case 22:
        return '916';
      case 21:
        return '875';
      case 18:
        return '750';
      case 14:
        return '585';
      default:
        return '999.9';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: GoldBarsPainter(caliber: caliberText),
      ),
    );
  }
}

class GoldBarsPainter extends CustomPainter {
  final String caliber;

  GoldBarsPainter({required this.caliber});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Golden Gradients & Paints
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    // Deep gold shadow/bevel paint
    final Paint darkGoldPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF8A640F),
          Color(0xFFB8860B),
          Color(0xFF6E4E06),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Realistic shiny gold paint
    final Paint shinyGoldPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFD4AF37), // Metallic gold
          Color(0xFFFFDF73), // Brilliant gold highlight
          Color(0xFFC59B27), // Medium gold
          Color(0xFF9A7B1C), // Shadow gold
          Color(0xFFE5C07B), // Light gold
        ],
        stops: [0.0, 0.25, 0.5, 0.75, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Highlights
    final Paint highlightPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFF6D1),
          Color(0xFFD4AF37),
          Color(0xFFFFF0A5),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Engraving paint for text
    final Paint engravePaint = Paint()
      ..color = const Color(0xFF6E4E06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // --- DRAW BAR 1 (Bottom Bar, slightly tilted) ---
    canvas.save();
    // Position bottom bar
    canvas.translate(w * 0.1, h * 0.35);
    canvas.rotate(0.2); // Tilted about 11 degrees

    final double bWidth = w * 0.65;
    final double bHeight = h * 0.32;

    // Shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(5, 5, bWidth, bHeight),
        const Radius.circular(4),
      ),
      shadowPaint,
    );

    // Bottom Base (3D Side Bevel)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, bWidth, bHeight),
        const Radius.circular(4),
      ),
      darkGoldPaint,
    );

    // Inner Face (Top surface of the ingot)
    final double insetX = bWidth * 0.08;
    final double insetY = bHeight * 0.12;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(insetX, insetY, bWidth - (insetX * 2), bHeight - (insetY * 2)),
        const Radius.circular(2),
      ),
      shinyGoldPaint,
    );

    // Draw bottom bar text engravings
    _drawEngravedText(canvas, bWidth, bHeight, caliber, engravePaint);

    canvas.restore();


    // --- DRAW BAR 2 (Top Bar, leaning over Bar 1) ---
    canvas.save();
    // Position top bar leaning over Bar 1
    canvas.translate(w * 0.36, h * 0.12);
    canvas.rotate(-0.55); // Leaning at ~31 degrees

    final double tWidth = w * 0.65;
    final double tHeight = h * 0.32;

    // Shadow of top bar onto bottom bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6, 8, tWidth, tHeight),
        const Radius.circular(4),
      ),
      shadowPaint,
    );

    // Top Base (3D Bevel)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, tWidth, tHeight),
        const Radius.circular(4),
      ),
      darkGoldPaint,
    );

    // Top Face (Top surface of the second ingot)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(insetX, insetY, tWidth - (insetX * 2), tHeight - (insetY * 2)),
        const Radius.circular(2),
      ),
      highlightPaint,
    );

    // Draw top bar text engravings
    _drawEngravedText(canvas, tWidth, tHeight, caliber, engravePaint);

    canvas.restore();
  }

  void _drawEngravedText(Canvas canvas, double width, double height, String caliber, Paint engravePaint) {
    // 1. Draw Octagon emblem on top face
    final double embX = width * 0.22;
    final double embY = height * 0.5;
    final double r = height * 0.25;

    final Path octPath = Path();
    for (int i = 0; i < 8; i++) {
      final double angle = (i * 45) * 3.14159 / 180;
      final double px = embX + r * 0.8 * Math.cos(angle);
      final double py = embY + r * 0.5 * Math.sin(angle); // Squished for isometric perspective
      if (i == 0) {
        octPath.moveTo(px, py);
      } else {
        octPath.lineTo(px, py);
      }
    }
    octPath.close();
    canvas.drawPath(octPath, engravePaint);

    // Mini internal details for logo
    canvas.drawCircle(Offset(embX, embY), r * 0.15, engravePaint);

    // 2. Draw "FINE GOLD" and caliber text
    const textStyle = TextStyle(
      color: Color(0xFF6E4E06),
      fontWeight: FontWeight.w900,
      fontSize: 5.5,
      fontFamily: 'monospace',
      letterSpacing: 0.1,
    );

    final TextPainter tpFineGold = TextPainter(
      text: const TextSpan(text: 'FINE GOLD', style: textStyle),
      textDirection: TextDirection.ltr,
    )..layout();

    final TextPainter tpCaliber = TextPainter(
      text: TextSpan(text: caliber, style: textStyle.copyWith(fontSize: 6.5)),
      textDirection: TextDirection.ltr,
    )..layout();

    final TextPainter tpNetWt = TextPainter(
      text: const TextSpan(text: 'NET WT', style: textStyle.copyWith(fontSize: 3.5)),
      textDirection: TextDirection.ltr,
    )..layout();

    // Place text nicely centered inside the remaining right portion of the bar
    final double textStartX = width * 0.44;
    tpFineGold.paint(canvas, Offset(textStartX, height * 0.2));
    tpCaliber.paint(canvas, Offset(textStartX, height * 0.42));
    tpNetWt.paint(canvas, Offset(textStartX, height * 0.7));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Simple Math helper wrapper to avoid missing dart:math imports
class Math {
  static double cos(double radians) => double.parse(radians.toString()).toString() != ''
      ? javaMathCos(radians)
      : 0.0;
  static double sin(double radians) => javaMathSin(radians);

  static double javaMathCos(double rad) {
    // Simple Taylor series approximation for cosine
    double x = rad % (2 * 3.1415926535);
    if (x < 0) x = -x;
    // Fast approximation
    double res = 1.0;
    double term = 1.0;
    for (int i = 1; i <= 6; i++) {
      term *= -x * x / ((2 * i - 1) * (2 * i));
      res += term;
    }
    return res;
  }

  static double javaMathSin(double rad) {
    // Simple Taylor series approximation for sine
    double x = rad % (2 * 3.1415926535);
    double res = x;
    double term = x;
    for (int i = 1; i <= 6; i++) {
      term *= -x * x / ((2 * i) * (2 * i + 1));
      res += term;
    }
    return res;
  }
}
