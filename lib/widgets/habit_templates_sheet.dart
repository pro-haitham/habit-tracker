import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../models/habit_template.dart';
import '../l10n/app_localizations.dart';

class HabitTemplatesSheet extends StatelessWidget {
  final ThemeColors themeColors;
  final Function(List<HabitTemplateItem> items, bool applyToAllWeeks) onApplyTemplate;

  const HabitTemplatesSheet({
    super.key,
    required this.themeColors,
    required this.onApplyTemplate,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final templates = HabitTemplatePresets.getPresets();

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
              l10n.translate('habit_templates_title'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'serif',
                fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                color: themeColors.textColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.translate('habit_templates_sub'),
              style: TextStyle(
                fontSize: 12.5,
                color: themeColors.textColor.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            ...templates.map((tpl) {
              return Container(
                margin: const EdgeInsets.only(bottom: 14.0),
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: themeColors.backgroundColor,
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          tpl.categoryEmoji,
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.isArabic ? tpl.titleAr : tpl.titleEn,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'serif',
                              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                              color: themeColors.textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: tpl.items.map((item) {
                        final name = l10n.isArabic ? item.nameAr : item.nameEn;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                          decoration: BoxDecoration(
                            color: themeColors.textColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                          child: Text(
                            '$name (${item.weeklyTarget}x)',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: themeColors.textColor,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    // Non-overflowing Wrap for Action Buttons
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: themeColors.textColor.withValues(alpha: 0.4)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            onApplyTemplate(tpl.items, false);
                            Navigator.pop(context);
                          },
                          child: Text(
                            l10n.isArabic ? 'الأسبوع الحالي' : 'Current Week',
                            style: TextStyle(fontSize: 12, color: themeColors.textColor),
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: themeColors.textColor,
                            foregroundColor: themeColors.backgroundColor,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            onApplyTemplate(tpl.items, true);
                            Navigator.pop(context);
                          },
                          child: Text(
                            l10n.isArabic ? 'كل الأسابيع' : 'All Weeks',
                            style: TextStyle(fontSize: 12, color: themeColors.backgroundColor),
                          ),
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
