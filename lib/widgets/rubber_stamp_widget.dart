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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        border: Border.all(
          color: color.withValues(alpha: 0.6),
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(10.0),
        color: color.withValues(alpha: 0.15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 2),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0.2,
              fontFamily: 'serif',
              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
            ),
          ),
        ],
      ),
    );
  }
}
