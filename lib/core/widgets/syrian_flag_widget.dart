import 'package:flutter/material.dart';

class SyrianFlagWidget extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SyrianFlagWidget({
    super.key,
    this.width = 36,
    this.height = 24,
    this.borderRadius = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white12, width: 0.5),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Green band
          Expanded(
            child: Container(color: const Color(0xFF007A3D)),
          ),
          // White band with 3 red stars
          Expanded(
            child: Container(
              color: Colors.white,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final starSize = constraints.maxHeight * 0.8;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: List.generate(
                      3,
                      (index) => Icon(
                        Icons.star,
                        color: const Color(0xFFCE1126),
                        size: starSize,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // Black band
          Expanded(
            child: Container(color: Colors.black),
          ),
        ],
      ),
    );
  }
}
