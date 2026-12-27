import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../models/app_settings.dart';
import '../utils/time_parser.dart';
import '../services/notification_service.dart';
import 'day_circle.dart';
import 'dashed_underline.dart';
import 'dashed_pill_header.dart';

class HabitRow extends StatefulWidget {
  final Habit habit;
  final int index;
  final Function(String name, int? remHour, int? remMin) onNameAndReminderChanged;
  final Function(int dayIndex) onToggleCompletion;
  final Function(int dayIndex) onToggleSkipped;
  final Function(int target) onWeeklyTargetChanged;
  final VoidCallback onDelete;
  final double dayColumnWidth;
  final MarkStyle markStyle;
  final bool soundEnabled;
  final Color textColor;
  final bool isDark;

  const HabitRow({
    super.key,
    required this.habit,
    required this.index,
    required this.onNameAndReminderChanged,
    required this.onToggleCompletion,
    required this.onToggleSkipped,
    required this.onWeeklyTargetChanged,
    required this.onDelete,
    this.dayColumnWidth = 32.0,
    this.markStyle = MarkStyle.pastelFill,
    this.soundEnabled = false,
    this.textColor = const Color(0xFF3D2E28),
    this.isDark = false,
  });

  @override
  State<HabitRow> createState() => _HabitRowState();
}

class _HabitRowState extends State<HabitRow> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  bool _reminderDismissed = false;
  int? _activeRemHour;
  int? _activeRemMin;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.habit.habitName);
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);

    _activeRemHour = widget.habit.reminderHour;
    _activeRemMin = widget.habit.reminderMinute;

    _checkAutoDetectedTime(_controller.text, isInitial: true);
  }

  @override
  void didUpdateWidget(covariant HabitRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.habit.habitName != widget.habit.habitName &&
        _controller.text != widget.habit.habitName) {
      _controller.text = widget.habit.habitName;
    }
    if (oldWidget.habit.reminderHour != widget.habit.reminderHour ||
        oldWidget.habit.reminderMinute != widget.habit.reminderMinute) {
      _activeRemHour = widget.habit.reminderHour;
      _activeRemMin = widget.habit.reminderMinute;
    }
  }

  void _checkAutoDetectedTime(String val, {bool isInitial = false}) {
    if (_reminderDismissed) return;

    final parsed = TimeParser.parse(val);
    if (parsed != null) {
      if (_activeRemHour != parsed.hour || _activeRemMin != parsed.minute) {
        setState(() {
          _activeRemHour = parsed.hour;
          _activeRemMin = parsed.minute;
        });
        if (!isInitial) {
          _updateReminderNotification(parsed.hour, parsed.minute);
        }
      }
    }
  }

  void _updateReminderNotification(int? hour, int? min) {
    widget.onNameAndReminderChanged(_controller.text, hour, min);
    if (widget.habit.id != null) {
      if (hour != null && min != null) {
        NotificationService.instance.scheduleHabitReminder(
          habitId: widget.habit.id!,
          habitName: _controller.text.isEmpty ? 'Habit' : _controller.text,
          hour: hour,
          minute: min,
        );
      } else {
        NotificationService.instance.cancelHabitReminder(widget.habit.id!);
      }
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      widget.onNameAndReminderChanged(_controller.text, _activeRemHour, _activeRemMin);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showTargetSelector(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Weekly Target'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(7, (i) {
            final targetVal = i + 1;
            final isSelected = (widget.habit.weeklyTarget == targetVal);
            return ListTile(
              dense: true,
              title: Text('${targetVal}x per week'),
              trailing: isSelected ? const Icon(Icons.check, size: 16) : null,
              onTap: () {
                widget.onWeeklyTargetChanged(targetVal);
                Navigator.pop(ctx);
              },
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weekTheme = WeekTheme.getForWeek(widget.habit.weekNumber, isDark: widget.isDark);

    String? displayReminderText;
    if (_activeRemHour != null && _activeRemMin != null && !_reminderDismissed) {
      final parsed = ParsedTimeResult(
        hour: _activeRemHour!,
        minute: _activeRemMin!,
        matchedText: '',
      );
      displayReminderText = parsed.formatDisplay12H();
    }

    return Dismissible(
      key: ValueKey('habit_${widget.habit.id}_${widget.habit.weekNumber}_${widget.habit.sortOrder}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16.0),
        color: const Color(0xFFFDF2F3),
        child: const Icon(
          Icons.delete_outline,
          color: Color(0xFFE07A85),
        ),
      ),
      onDismissed: (_) {
        if (widget.habit.id != null) {
          NotificationService.instance.cancelHabitReminder(widget.habit.id!);
        }
        widget.onDelete();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Reorder Drag Handle
                ReorderableDelayedDragStartListener(
                  index: widget.index,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4.0),
                    child: Icon(
                      Icons.drag_indicator,
                      size: 16,
                      color: widget.textColor.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                // Left side: Habit text field on dashed underline line + target badge if < 7
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6.0, bottom: 2.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: DashedUnderlineWidget(
                            color: widget.textColor.withValues(alpha: 0.5),
                            strokeWidth: 1.2,
                            dashWidth: 4.0,
                            dashSpace: 3.0,
                            bottomPadding: 2.0,
                            child: TextField(
                              controller: _controller,
                              focusNode: _focusNode,
                              onChanged: (val) {
                                _checkAutoDetectedTime(val);
                                widget.onNameAndReminderChanged(val, _activeRemHour, _activeRemMin);
                              },
                              style: TextStyle(
                                color: widget.textColor,
                                fontSize: 14,
                                fontFamily: 'monospace',
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 4.0),
                                hintText: '',
                              ),
                            ),
                          ),
                        ),
                        // Weekly Target Badge ONLY shown when weeklyTarget < 7
                        if (widget.habit.weeklyTarget < 7)
                          GestureDetector(
                            onTap: () => _showTargetSelector(context),
                            child: Container(
                              margin: const EdgeInsets.only(left: 4.0),
                              padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 2.0),
                              decoration: BoxDecoration(
                                color: weekTheme.borderColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8.0),
                                border: Border.all(
                                  color: weekTheme.borderColor,
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                '${widget.habit.weeklyTarget}x',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: widget.textColor,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // Right side: 7 Day circles
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(7, (index) {
                    return SizedBox(
                      width: widget.dayColumnWidth,
                      child: Center(
                        child: DayCircle(
                          dayState: widget.habit.completions[index],
                          accentColor: weekTheme.accentColor,
                          textColor: widget.textColor,
                          markStyle: widget.markStyle,
                          soundEnabled: widget.soundEnabled,
                          onTap: () => widget.onToggleCompletion(index),
                          onLongPress: () => widget.onToggleSkipped(index),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
            // Live Reminder Chip
            if (displayReminderText != null) ...[
              Padding(
                padding: const EdgeInsets.only(left: 20.0, top: 2.0, bottom: 2.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                  decoration: BoxDecoration(
                    color: weekTheme.borderColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.notifications_active, size: 11, color: widget.textColor),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(
                              hour: _activeRemHour ?? 9,
                              minute: _activeRemMin ?? 0,
                            ),
                          );
                          if (picked != null) {
                            setState(() {
                              _activeRemHour = picked.hour;
                              _activeRemMin = picked.minute;
                            });
                            _updateReminderNotification(picked.hour, picked.minute);
                          }
                        },
                        child: Text(
                          'Daily $displayReminderText',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: widget.textColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _reminderDismissed = true;
                            _activeRemHour = null;
                            _activeRemMin = null;
                          });
                          _updateReminderNotification(null, null);
                        },
                        child: Icon(Icons.close, size: 12, color: widget.textColor),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
