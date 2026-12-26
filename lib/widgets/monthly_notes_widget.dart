import 'package:flutter/material.dart';

class MultiLineDashedBackgroundPainter extends CustomPainter {
  final Color color;
  final double lineHeight;
  final int lineCount;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;

  MultiLineDashedBackgroundPainter({
    required this.color,
    required this.lineHeight,
    this.lineCount = 4,
    this.strokeWidth = 1.0,
    this.dashWidth = 4.0,
    this.dashSpace = 3.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    for (int i = 1; i <= lineCount; i++) {
      final y = i * lineHeight;
      if (y > size.height) break;

      double startX = 0;
      while (startX < size.width) {
        final endX = (startX + dashWidth > size.width) ? size.width : startX + dashWidth;
        canvas.drawLine(Offset(startX, y), Offset(endX, y), paint);
        startX += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant MultiLineDashedBackgroundPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.lineHeight != lineHeight ||
        oldDelegate.lineCount != lineCount;
  }
}

class MonthlyNotesWidget extends StatefulWidget {
  final String notes;
  final ValueChanged<String> onNotesChanged;
  final Color textColor;

  const MonthlyNotesWidget({
    super.key,
    required this.notes,
    required this.onNotesChanged,
    this.textColor = const Color(0xFF3D2E28),
  });

  @override
  State<MonthlyNotesWidget> createState() => _MonthlyNotesWidgetState();
}

class _MonthlyNotesWidgetState extends State<MonthlyNotesWidget> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.notes);
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant MonthlyNotesWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notes != widget.notes && _controller.text != widget.notes) {
      _controller.text = widget.notes;
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      widget.onNotesChanged(_controller.text);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double fontSize = 13.5;
    const double lineSpacing = 24.0;

    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Notes',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              fontFamily: 'serif',
              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
              color: widget.textColor,
            ),
          ),
          const SizedBox(height: 8.0),
          CustomPaint(
            painter: MultiLineDashedBackgroundPainter(
              color: widget.textColor.withValues(alpha: 0.4),
              lineHeight: lineSpacing,
              lineCount: 4,
              strokeWidth: 1.0,
              dashWidth: 4.0,
              dashSpace: 3.0,
            ),
            child: SizedBox(
              height: lineSpacing * 4,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                maxLines: 4,
                minLines: 4,
                onChanged: (val) {
                  widget.onNotesChanged(val);
                },
                style: TextStyle(
                  color: widget.textColor,
                  fontSize: fontSize,
                  fontFamily: 'monospace',
                  height: lineSpacing / fontSize,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: 'Add monthly notes or reflections...',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    fontFamily: 'monospace',
                    fontStyle: FontStyle.italic,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
