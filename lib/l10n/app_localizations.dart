import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  bool get isArabic => locale.languageCode == 'ar';

  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'app_title': 'habit tracker',
      'month_label': 'Month:',
      'week_title': 'Week',
      'add_habit': 'Add habit',
      'notes_title': 'Notes',
      'notes_placeholder': 'Add monthly notes or reflections...',
      'jump_to_today': 'Jump to Today',
      'settings_title': 'Stationery Settings',
      'paper_theme': 'Paper Theme',
      'week_palette': 'Week Palette',
      'check_mark_style': 'Check Mark Style',
      'pen_sound': 'Pen Sound Feedback',
      'pen_sound_sub': 'Play subtle tick on check-in',
      'daily_reminders': 'Daily Reminders',
      'daily_reminders_sub': 'Offline notification at scheduled time',
      'reminder_time': 'Reminder Time',
      'language': 'Language',
      'app_lock': 'App Lock',
      'app_lock_sub': 'Require Biometrics / PIN to unlock app',
      'enter_pin': 'Enter PIN to unlock',
      'set_pin': 'Set 4-digit PIN',
      'monthly_overview': 'Monthly Overview',
      'overall_completion': 'Overall Target Completion',
      'active_streak': 'Active Streak',
      'top_habit': 'Top Habit',
      'weekly_breakdown': 'Weekly Breakdown',
      'copy_prev_month': 'Copy habits from previous month',
      'sync_w1': 'Sync Week 1 habits to all weeks',
      'clear_month': 'Clear current month',
      'toggle_w5': 'Toggle Week 5',
      'apply_template': 'Apply Habit Template',
      'habit_templates_title': 'Habit Templates',
      'habit_templates_sub': 'Choose a preset to populate your weekly sheet',
      'export_backup': 'Export Backup (JSON)',
      'import_backup': 'Import Backup (JSON)',
      'sun': 'Sun',
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'student_focus': 'Student Focus',
      'fitness': 'Fitness',
      'mindfulness': 'Mindfulness',
      'spiritual': 'Spiritual',
      'apply_to_week': 'Apply to Current Week',
      'apply_to_month': 'Apply to All Weeks in Month',
    },
    'ar': {
      'app_title': 'متابع العادات',
      'month_label': 'الشهر:',
      'week_title': 'الأسبوع',
      'add_habit': 'إضافة عادة',
      'notes_title': 'ملاحظات',
      'notes_placeholder': 'إضافة ملاحظات أو أفكار شهرية...',
      'jump_to_today': 'العودة لليوم',
      'settings_title': 'إعدادات المفكرة',
      'paper_theme': 'نمط الورق',
      'week_palette': 'ألوان الأسابيع',
      'check_mark_style': 'شكل العلامة',
      'pen_sound': 'صوت القلم',
      'pen_sound_sub': 'تشغيل صوت نقع القلم عند التحديد',
      'daily_reminders': 'التذكير اليومي',
      'daily_reminders_sub': 'إشعار تذكير بدون إنترنت في الوقت المحدد',
      'reminder_time': 'وقت التذكير',
      'language': 'اللغة',
      'app_lock': 'قفل التطبيق',
      'app_lock_sub': 'تفعيل القفل بالبصمة أو الرمز',
      'enter_pin': 'أدخل الرمز لفتح التطبيق',
      'set_pin': 'تعيين رمز مكون من 4 أرقام',
      'monthly_overview': 'الملخص الشهرى',
      'overall_completion': 'نسبة الإنجاز الإجمالية',
      'active_streak': 'السلسلة الحالية',
      'top_habit': 'أفضل عادة',
      'weekly_breakdown': 'التفصيل الأسبوعي',
      'copy_prev_month': 'نسخ عادات الشهر السابق',
      'sync_w1': 'مزامنة عادات الأسبوع الأول لجميع الأسابيع',
      'clear_month': 'مسح بيانات الشهر الحالي',
      'toggle_w5': 'إظهار/إخفاء الأسبوع الخامس',
      'apply_template': 'تطبيق نموذج عادات جاهز',
      'habit_templates_title': 'نماذج العادات الجاهزة',
      'habit_templates_sub': 'اختر نموذجاً لتعبئة جدولك الأسبوعي',
      'export_backup': 'تصدير نسخة احتياطية (JSON)',
      'import_backup': 'استيراد نسخة احتياطية (JSON)',
      'sun': 'أحد',
      'mon': 'إثنين',
      'tue': 'ثلاثاء',
      'wed': 'أربعاء',
      'thu': 'خميس',
      'fri': 'جمعة',
      'sat': 'سبت',
      'student_focus': 'تركيز الطلاب',
      'fitness': 'اللياقة والصحة',
      'mindfulness': 'التأمل والسكينة',
      'spiritual': 'الجانب الروحي والديني',
      'apply_to_week': 'تطبيق على الأسبوع الحالي',
      'apply_to_month': 'تطبيق على جميع أسابيع الشهر',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
