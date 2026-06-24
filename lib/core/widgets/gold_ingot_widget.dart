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

    // Draw base shadow for the stack
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawOval(
      Rect.fromLTRB(w * 0.05, h * 0.7, w * 0.9, h * 0.95),
      shadowPaint,
    );

    // --- DRAW BOTTOM GOLD BAR (Tilted Right, Lying Flat) ---
    _draw3DGoldBar(
      canvas: canvas,
      x: w * 0.05,
      y: h * 0.42,
      width: w * 0.65,
      height: h * 0.35,
      rotation: 0.15, // Slightly tilted
      isTopBar: false,
    );

    // --- DRAW TOP GOLD BAR (Leaning Left, Stacked On Top) ---
    _draw3DGoldBar(
      canvas: canvas,
      x: w * 0.32,
      y: h * 0.12,
      width: w * 0.65,
      height: h * 0.35,
      rotation: -0.45, // Stacked and leaning
      isTopBar: true,
    );
  }

  void _draw3DGoldBar({
    required Canvas canvas,
    required double x,
    required double y,
    required double width,
    required double height,
    required double rotation,
    required bool isTopBar,
  }) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rotation);

    // Dimensions of the bar's base
    final double W = width;
    final double H = height;

    // Bevel depths
    final double bevelX = W * 0.06;
    final double bevelY = H * 0.15;
    // Thickness/height of the 3D block
    final double depth = H * 0.25;

    // 1. Draw Cast shadow of the bar itself
    final Paint barShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, depth + 2, W, H),
        const Radius.circular(3),
      ),
      barShadow,
    );

    // Define coordinates of the bottom base polygon (3D Bottom Face)
    final Offset p0 = Offset(0, H + depth);
    final Offset p1 = Offset(W, H + depth);
    final Offset p2 = Offset(W - bevelX, depth);
    final Offset p3 = Offset(bevelX, depth);

    // Define coordinates of the intermediate top surface (3D Top Face)
    final Offset t0 = Offset(bevelX, H);
    final Offset t1 = Offset(W - bevelX, H);
    final Offset t2 = Offset(W - bevelX * 2, bevelY);
    final Offset t3 = Offset(bevelX * 2, bevelY);

    // --- PAINTS AND GRADIENTS ---
    // Deep metallic gold shadow for side faces
    final Paint shadowFacePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF6E4E06), Color(0xFF9E7815), Color(0xFF4A3302)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, W, H));

    // Mid-tone gold paint
    final Paint midFacePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFD4AF37), Color(0xFFB8860B), Color(0xFF8A640F)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, W, H));

    // High gloss reflective top face paint
    final Paint topFacePaint = Paint()
      ..shader = LinearGradient(
        colors: isTopBar
            ? [
                const Color(0xFFFFF7D6), // Ultra bright highlight
                const Color(0xFFE5C07B),
                const Color(0xFFFFF0A5),
                const Color(0xFFD4AF37),
                const Color(0xFF9E7815),
              ]
            : [
                const Color(0xFFFFF0A5), // Slightly softer highlights for bottom bar
                const Color(0xFFD4AF37),
                const Color(0xFFB8860B),
                const Color(0xFF8A640F),
              ],
        stops: isTopBar ? const [0.0, 0.25, 0.5, 0.8, 1.0] : const [0.0, 0.35, 0.7, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, W, H));

    // Specular highlight edge lines
    final Paint linePaint = Paint()
      ..color = const Color(0xFFFFF9E6).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Dark engraving paint
    final Paint engravePaint = Paint()
      ..color = const Color(0xFF523904)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // --- DRAW 3D BEVELED SIDE WALLS ---
    // Bottom wall (T0 -> T1 -> P1 -> P0)
    final Path bottomWall = Path()
      ..moveTo(t0.dx, t0.dy)
      ..lineTo(t1.dx, t1.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p0.dx, p0.dy)
      ..close();
    canvas.drawPath(bottomWall, shadowFacePaint);

    // Left wall (P3 -> T3 -> T0 -> P0)
    final Path leftWall = Path()
      ..moveTo(p3.dx, p3.dy)
      ..lineTo(t3.dx, t3.dy)
      ..lineTo(t0.dx, t0.dy)
      ..lineTo(p0.dx, p0.dy)
      ..close();
    canvas.drawPath(leftWall, midFacePaint);

    // Right wall (P2 -> T2 -> T1 -> P1)
    final Path rightWall = Path()
      ..moveTo(p2.dx, p2.dy)
      ..lineTo(t2.dx, t2.dy)
      ..lineTo(t1.dx, t1.dy)
      ..lineTo(p1.dx, p1.dy)
      ..close();
    canvas.drawPath(rightWall, shadowFacePaint);

    // Top wall (P3 -> P2 -> T2 -> T3)
    final Path topWall = Path()
      ..moveTo(p3.dx, p3.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(t2.dx, t2.dy)
      ..lineTo(t3.dx, t3.dy)
      ..close();
    canvas.drawPath(topWall, topFacePaint);

    // --- DRAW SHINY TOP FACE ---
    final Path topFace = Path()
      ..moveTo(t0.dx, t0.dy)
      ..lineTo(t1.dx, t1.dy)
      ..lineTo(t2.dx, t2.dy)
      ..lineTo(t3.dx, t3.dy)
      ..close();
    canvas.drawPath(topFace, topFacePaint);

    // Highlight border stroke on top face to make it pop
    canvas.drawPath(topFace, linePaint);

    // --- DRAW TEXT ENGRAVINGS ---
    _drawEngravedText(canvas, t0, t1, t2, t3, engravePaint);

    canvas.restore();
  }

  void _drawEngravedText(Canvas canvas, Offset t0, Offset t1, Offset t2, Offset t3, Paint engravePaint) {
    // Determine bounds of top face for positioning text
    final double left = t3.dx;
    final double right = t1.dx;
    final double top = t3.dy;
    final double bottom = t0.dy;
    final double width = right - left;
    final double height = bottom - top;

    // 1. Drawing the Octagon logo emblem
    final double logoX = left + width * 0.22;
    final double logoY = top + height * 0.5;
    final double r = height * 0.26;

    final Path octPath = Path();
    for (int i = 0; i < 8; i++) {
      final double angle = (i * 45) * 3.14159 / 180;
      final double px = logoX + r * 0.7 * Math.cos(angle);
      final double py = logoY + r * 0.45 * Math.sin(angle); // Squished vertically for perspective
      if (i == 0) {
        octPath.moveTo(px, py);
      } else {
        octPath.lineTo(px, py);
      }
    }
    octPath.close();
    canvas.drawPath(octPath, engravePaint);

    // Core of logo
    canvas.drawCircle(Offset(logoX, logoY), r * 0.12, engravePaint);

    // 2. Texts
    const textStyle = TextStyle(
      color: Color(0xFF523904),
      fontWeight: FontWeight.w900,
      fontSize: 5.5,
      fontFamily: 'monospace',
      letterSpacing: 0.15,
    );

    final TextPainter tpFineGold = TextPainter(
      text: const TextSpan(text: 'FINE GOLD', style: textStyle),
      textDirection: TextDirection.ltr,
    )..layout();

    final TextPainter tpCaliber = TextPainter(
      text: TextSpan(text: caliber, style: textStyle.copyWith(fontSize: 6.8)),
      textDirection: TextDirection.ltr,
    )..layout();

    final TextPainter tpNetWt = TextPainter(
      text: TextSpan(text: 'NET WT', style: textStyle.copyWith(fontSize: 3.5)),
      textDirection: TextDirection.ltr,
    )..layout();

    // Place text centered in the right half of the top face
    final double textX = left + width * 0.46;
    tpFineGold.paint(canvas, Offset(textX, top + height * 0.16));
    tpCaliber.paint(canvas, Offset(textX, top + height * 0.40));
    tpNetWt.paint(canvas, Offset(textX, top + height * 0.72));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Math {
  static double cos(double radians) => javaMathCos(radians);
  static double sin(double radians) => javaMathSin(radians);

  static double javaMathCos(double rad) {
    double x = rad % (2 * 3.1415926535);
    if (x < 0) x = -x;
    double res = 1.0;
    double term = 1.0;
    for (int i = 1; i <= 6; i++) {
      term *= -x * x / ((2 * i - 1) * (2 * i));
      res += term;
    }
    return res;
  }

  static double javaMathSin(double rad) {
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
