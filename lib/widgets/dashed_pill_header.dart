import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import 'dashed_border_painter.dart';
import 'rubber_stamp_widget.dart';

class WeekTheme {
  final Color borderColor;
  final Color tintColor;
  final Color accentColor;

  const WeekTheme({
    required this.borderColor,
    required this.tintColor,
    required this.accentColor,
  });

  static const Map<WeekPalette, Map<int, WeekTheme>> paletteThemes = {
    WeekPalette.classic: {
      1: WeekTheme(borderColor: Color(0xFFE07A85), tintColor: Color(0xFFFDF2F3), accentColor: Color(0xFFE07A85)),
      2: WeekTheme(borderColor: Color(0xFF68B3A0), tintColor: Color(0xFFF1F9F7), accentColor: Color(0xFF68B3A0)),
      3: WeekTheme(borderColor: Color(0xFFC28C2C), tintColor: Color(0xFFFBF7EE), accentColor: Color(0xFFC28C2C)),
      4: WeekTheme(borderColor: Color(0xFF3E6399), tintColor: Color(0xFFF1F5FA), accentColor: Color(0xFF3E6399)),
      5: WeekTheme(borderColor: Color(0xFF8B7BB8), tintColor: Color(0xFFF6F3F9), accentColor: Color(0xFF8B7BB8)),
    },
    WeekPalette.earthTones: {
      1: WeekTheme(borderColor: Color(0xFFC67D63), tintColor: Color(0xFFFAF2EF), accentColor: Color(0xFFC67D63)),
      2: WeekTheme(borderColor: Color(0xFF8C9A7D), tintColor: Color(0xFFF3F5F1), accentColor: Color(0xFF8C9A7D)),
      3: WeekTheme(borderColor: Color(0xFFC29B61), tintColor: Color(0xFFFAF6EE), accentColor: Color(0xFFC29B61)),
      4: WeekTheme(borderColor: Color(0xFF7D8491), tintColor: Color(0xFFF2F3F5), accentColor: Color(0xFF7D8491)),
      5: WeekTheme(borderColor: Color(0xFF9E7B77), tintColor: Color(0xFFF7F2F2), accentColor: Color(0xFF9E7B77)),
    },
    WeekPalette.matchaCream: {
      1: WeekTheme(borderColor: Color(0xFF7A9A7E), tintColor: Color(0xFFF2F6F3), accentColor: Color(0xFF7A9A7E)),
      2: WeekTheme(borderColor: Color(0xFFA3B899), tintColor: Color(0xFFF5F8F3), accentColor: Color(0xFFA3B899)),
      3: WeekTheme(borderColor: Color(0xFFC5B896), tintColor: Color(0xFFFAF7EF), accentColor: Color(0xFFC5B896)),
      4: WeekTheme(borderColor: Color(0xFF6D847B), tintColor: Color(0xFFF1F5F3), accentColor: Color(0xFF6D847B)),
      5: WeekTheme(borderColor: Color(0xFF99A88C), tintColor: Color(0xFFF4F6F2), accentColor: Color(0xFF99A88C)),
    },
    WeekPalette.monochrome: {
      1: WeekTheme(borderColor: Color(0xFF3D2E28), tintColor: Color(0xFFF5F2EE), accentColor: Color(0xFF3D2E28)),
      2: WeekTheme(borderColor: Color(0xFF5A4A42), tintColor: Color(0xFFF5F2EE), accentColor: Color(0xFF5A4A42)),
      3: WeekTheme(borderColor: Color(0xFF78675F), tintColor: Color(0xFFF5F2EE), accentColor: Color(0xFF78675F)),
      4: WeekTheme(borderColor: Color(0xFF4A3B34), tintColor: Color(0xFFF5F2EE), accentColor: Color(0xFF4A3B34)),
      5: WeekTheme(borderColor: Color(0xFF66564E), tintColor: Color(0xFFF5F2EE), accentColor: Color(0xFF66564E)),
    },
  };

  static WeekTheme getForWeek(int weekNumber, {WeekPalette palette = WeekPalette.classic, bool isDark = false}) {
    final paletteMap = paletteThemes[palette] ?? paletteThemes[WeekPalette.classic]!;
    final theme = paletteMap[weekNumber] ?? paletteMap[1]!;
    if (isDark) {
      return WeekTheme(
        borderColor: theme.borderColor,
        tintColor: theme.borderColor.withValues(alpha: 0.15),
        accentColor: theme.borderColor,
      );
    }
    return theme;
  }
}

class DashedPillHeader extends StatelessWidget {
  final int weekNumber;
  final double dayColumnWidth;
  final bool isCurrentMonth;
  final int highlightedDayIndex;
  final Color textColor;
  final bool isDark;
  final WeekPalette palette;
  final bool isCompleted100;
  final String stampText;
  final int firstDayOfWeek; // DateTime.saturday (6), DateTime.sunday (7), DateTime.monday (1)

  const DashedPillHeader({
    super.key,
    required this.weekNumber,
    this.dayColumnWidth = 32.0,
    this.isCurrentMonth = false,
    this.highlightedDayIndex = -1,
    this.textColor = const Color(0xFF3D2E28),
    this.isDark = false,
    this.palette = WeekPalette.classic,
    this.isCompleted100 = false,
    this.stampText = '100%',
    this.firstDayOfWeek = DateTime.saturday,
  });

  static List<String> getDaysForStart(int startDay, {bool isArabic = false}) {
    final enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final arDays = ['إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];

    final daysList = isArabic ? arDays : enDays;
    final startIdx = (startDay - 1) % 7;
    return List.generate(7, (i) => daysList[(startIdx + i) % 7]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = WeekTheme.getForWeek(weekNumber, palette: palette, isDark: isDark);
    final textStyle = TextStyle(
      color: textColor,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      fontFamily: 'serif',
      fontFamilyFallback: const ['Georgia', 'Times New Roman'],
    );

    final displayDays = getDaysForStart(firstDayOfWeek, isArabic: false);

    return CustomPaint(
      painter: DashedBorderPainter(
        color: theme.borderColor,
        strokeWidth: 1.6,
        dashWidth: 5.0,
        dashSpace: 3.0,
        borderRadius: 18.0,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: theme.tintColor,
          borderRadius: BorderRadius.circular(18.0),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
        child: Row(
          children: [
            // Left: Week X Title + Rubber Stamp if 100%
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Week $weekNumber',
                      style: textStyle.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isCompleted100) ...[
                      const SizedBox(width: 6),
                      RubberStampWidget(
                        text: stampText,
                        color: theme.borderColor,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Right: Day headers
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(7, (index) {
                final day = displayDays[index];
                final isToday = (highlightedDayIndex == index);

                return SizedBox(
                  width: dayColumnWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        day,
                        style: textStyle.copyWith(
                          fontSize: 11.5,
                          fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
                          decoration: isToday ? TextDecoration.underline : TextDecoration.none,
                          decorationColor: theme.borderColor,
                          decorationThickness: 2.0,
                        ),
                      ),
                      if (isToday) ...[
                        const SizedBox(height: 1),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.borderColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
