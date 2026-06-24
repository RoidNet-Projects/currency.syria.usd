import 'package:flutter/material.dart';

class GoldIngotWidget extends StatelessWidget {
  final double width;
  final double height;

  const GoldIngotWidget({
    super.key,
    this.width = 36,
    this.height = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFFFF0A5), width: 0.5),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFD4AF37), // Metallic Gold
            Color(0xFFFFDF73), // Bright Gold reflection
            Color(0xFFAA7C11), // Dark Gold shadow
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 4,
            offset: const Offset(1, 2),
          )
        ],
      ),
      child: Center(
        child: Container(
          width: width * 0.8,
          height: height * 0.75,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
              colors: [
                Color(0xFFFFDF73), // Bright reflection
                Color(0xFFD4AF37), // Metallic Gold
                Color(0xFF996515), // Deep gold bevel shadow
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Center(
            child: Text(
              '999.9',
              style: TextStyle(
                fontSize: 7,
                fontWeight: FontWeight.w900,
                color: Color(0xFF4A3204), // Deep gold engraved text
                letterSpacing: 0.2,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
