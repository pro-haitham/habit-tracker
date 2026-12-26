import 'dart:math';
import 'package:flutter/material.dart';

class RubberStampWidget extends StatelessWidget {
  final String text;
  final Color color;

  const RubberStampWidget({
    super.key,
    this.text = '100%',
    this.color = const Color(0xFFE07A85),
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -6 * pi / 180, // -6 degrees
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
        decoration: BoxDecoration(
          border: Border.all(
            color: color.withValues(alpha: 0.85),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(4.0),
          color: color.withValues(alpha: 0.1),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: color.withValues(alpha: 0.9),
            letterSpacing: 0.8,
            fontFamily: 'serif',
            fontFamilyFallback: const ['Georgia', 'Times New Roman'],
          ),
        ),
      ),
    );
  }
}
