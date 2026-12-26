import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_settings.dart';

class DayCircle extends StatelessWidget {
  final int dayState; // 0 = empty, 1 = completed, 2 = skipped
  final Color accentColor;
  final Color textColor;
  final MarkStyle markStyle;
  final bool soundEnabled;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final double size;

  const DayCircle({
    super.key,
    required this.dayState,
    required this.accentColor,
    this.textColor = const Color(0xFF3D2E28),
    this.markStyle = MarkStyle.pastelFill,
    this.soundEnabled = false,
    required this.onTap,
    required this.onLongPress,
    this.size = 22.0,
  });

  @override
  Widget build(BuildContext context) {
    final bool isCompleted = (dayState == 1);
    final bool isSkipped = (dayState == 2);
    const Color skippedColor = Color(0xFF8C7D75);

    return InkWell(
      borderRadius: BorderRadius.circular(size / 2),
      onTap: () {
        HapticFeedback.lightImpact();
        if (soundEnabled) {
          SystemSound.play(SystemSoundType.click);
        }
        onTap();
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        if (soundEnabled) {
          SystemSound.play(SystemSoundType.click);
        }
        onLongPress();
      },
      child: Padding(
        padding: const EdgeInsets.all(2.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isCompleted && markStyle == MarkStyle.pastelFill)
                ? accentColor
                : Colors.transparent,
            border: Border.all(
              color: isSkipped ? skippedColor : textColor,
              width: isSkipped ? 1.0 : 1.2,
            ),
          ),
          child: isSkipped
              ? Center(
                  child: Container(
                    width: size * 0.45,
                    height: 1.8,
                    color: skippedColor,
                  ),
                )
              : (isCompleted ? _buildMarkContent() : null),
        ),
      ),
    );
  }

  Widget _buildMarkContent() {
    switch (markStyle) {
      case MarkStyle.pastelFill:
        return Center(
          child: Icon(
            Icons.check,
            size: size * 0.7,
            color: textColor,
          ),
        );

      case MarkStyle.handDrawnCheck:
        return Center(
          child: CustomPaint(
            size: Size(size * 0.6, size * 0.6),
            painter: HandDrawnCheckPainter(color: textColor),
          ),
        );

      case MarkStyle.cross:
        return Center(
          child: Icon(
            Icons.close,
            size: size * 0.65,
            color: textColor,
          ),
        );

      case MarkStyle.solidDot:
        return Center(
          child: Container(
            width: size * 0.55,
            height: size * 0.55,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: textColor,
            ),
          ),
        );
    }
  }
}

class HandDrawnCheckPainter extends CustomPainter {
  final Color color;

  HandDrawnCheckPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.15, size.height * 0.5)
      ..lineTo(size.width * 0.45, size.height * 0.82)
      ..lineTo(size.width * 0.88, size.height * 0.18);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant HandDrawnCheckPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
