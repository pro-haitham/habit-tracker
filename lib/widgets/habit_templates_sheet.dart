import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/app_settings.dart';

class HabitTemplate {
  final String titleKey;
  final List<HabitTemplateItem> items;

  const HabitTemplate({
    required this.titleKey,
    required this.items,
  });
}

class HabitTemplateItem {
  final String nameEn;
  final String nameAr;
  final int weeklyTarget;

  const HabitTemplateItem({
    required this.nameEn,
    required this.nameAr,
    this.weeklyTarget = 7,
  });
}

class HabitTemplatesSheet extends StatelessWidget {
  final ThemeColors themeColors;
  final Function(List<HabitTemplateItem> items, bool applyToAllWeeks) onApplyTemplate;

  const HabitTemplatesSheet({
    super.key,
    required this.themeColors,
    required this.onApplyTemplate,
  });

  static const List<HabitTemplate> templates = [
    HabitTemplate(
      titleKey: 'student_focus',
      items: [
        HabitTemplateItem(nameEn: 'Study 2h', nameAr: 'دراسة ساعتين', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Review Notes', nameAr: 'مراجعة الدروس', weeklyTarget: 5),
        HabitTemplateItem(nameEn: 'No Phone Before Bed', nameAr: 'بدون هاتف قبل النوم', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Drink Water', nameAr: 'شرب الماء', weeklyTarget: 7),
      ],
    ),
    HabitTemplate(
      titleKey: 'fitness',
      items: [
        HabitTemplateItem(nameEn: 'Workout', nameAr: 'تمارين رياضية', weeklyTarget: 3),
        HabitTemplateItem(nameEn: '8k Steps', nameAr: '8 آلاف خطوة', weeklyTarget: 5),
        HabitTemplateItem(nameEn: 'Stretch 10m', nameAr: 'إطالة 10 دقائق', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Protein Goal', nameAr: 'هدف البروتين', weeklyTarget: 7),
      ],
    ),
    HabitTemplate(
      titleKey: 'mindfulness',
      items: [
        HabitTemplateItem(nameEn: 'Journal', nameAr: 'كتابة اليوميات', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Read 15m', nameAr: 'قراءة 15 دقيقة', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Meditate 10m', nameAr: 'التأمل 10 دقائق', weeklyTarget: 5),
        HabitTemplateItem(nameEn: 'Walk Outside', nameAr: 'المشي بالخارج', weeklyTarget: 4),
      ],
    ),
    HabitTemplate(
      titleKey: 'spiritual',
      items: [
        HabitTemplateItem(nameEn: 'Daily Prayers', nameAr: 'الصلوات الخمس', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Morning Adhkar', nameAr: 'أذكار الصباح والمساء', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Read Quran', nameAr: 'قراءة القرآن', weeklyTarget: 7),
        HabitTemplateItem(nameEn: 'Charity / Kindness', nameAr: 'الصدقة والإحسان', weeklyTarget: 7),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: themeColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: themeColors.textColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.translate('apply_template'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'serif',
                fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                color: themeColors.textColor,
              ),
            ),
            const SizedBox(height: 16),
            ...templates.map((tpl) {
              final title = l10n.translate(tpl.titleKey);
              return Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: themeColors.backgroundColor,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: themeColors.textColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tpl.items.map((i) => l10n.isArabic ? i.nameAr : i.nameEn).join(', '),
                      style: TextStyle(
                        fontSize: 12,
                        color: themeColors.textColor.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            onApplyTemplate(tpl.items, false);
                            Navigator.pop(context);
                          },
                          child: Text(l10n.translate('apply_to_week')),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () {
                            onApplyTemplate(tpl.items, true);
                            Navigator.pop(context);
                          },
                          child: Text(l10n.translate('apply_to_month')),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
