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

class HabitTemplatePreset {
  final String titleEn;
  final String titleAr;
  final String categoryEmoji;
  final List<HabitTemplateItem> items;

  const HabitTemplatePreset({
    required this.titleEn,
    required this.titleAr,
    required this.categoryEmoji,
    required this.items,
  });
}

class HabitTemplatePresets {
  static List<HabitTemplatePreset> getPresets() {
    return const [
      HabitTemplatePreset(
        titleEn: 'Student Focus',
        titleAr: 'تركيز الطلاب',
        categoryEmoji: '🎓',
        items: [
          HabitTemplateItem(nameEn: 'Study 2 Hours', nameAr: 'المذاكرة ساعتين', weeklyTarget: 5),
          HabitTemplateItem(nameEn: 'Read 15 Pages', nameAr: 'قراءة ١٥ صفحة', weeklyTarget: 7),
          HabitTemplateItem(nameEn: 'Review Lecture Notes', nameAr: 'مراجعة الملاحظات', weeklyTarget: 5),
          HabitTemplateItem(nameEn: 'No Phone During Study', nameAr: 'ترك الهاتف أثناء الدراسة', weeklyTarget: 6),
        ],
      ),
      HabitTemplatePreset(
        titleEn: 'Fitness & Health',
        titleAr: 'الرياضة والصحة',
        categoryEmoji: '💪',
        items: [
          HabitTemplateItem(nameEn: '30-Min Workout', nameAr: 'تمارين ٣٠ دقيقة', weeklyTarget: 4),
          HabitTemplateItem(nameEn: 'Drink 2L Water', nameAr: 'شرب لترين ماء', weeklyTarget: 7),
          HabitTemplateItem(nameEn: '10,000 Steps', nameAr: '١٠ آلاف خطوة', weeklyTarget: 6),
          HabitTemplateItem(nameEn: 'Sleep by 11 PM', nameAr: 'النوم قبل ١١ مساءً', weeklyTarget: 7),
        ],
      ),
      HabitTemplatePreset(
        titleEn: 'Mindfulness & Well-being',
        titleAr: 'اليقظة الذهنية والراحة',
        categoryEmoji: '🧘',
        items: [
          HabitTemplateItem(nameEn: '10-Min Meditation', nameAr: 'تأمل ١٠ دقائق', weeklyTarget: 7),
          HabitTemplateItem(nameEn: 'Morning Journaling', nameAr: 'كتابة اليوميات', weeklyTarget: 5),
          HabitTemplateItem(nameEn: 'Outdoor Walk', nameAr: 'مشي في الهواء الطلق', weeklyTarget: 4),
          HabitTemplateItem(nameEn: 'Digital Detox Hour', nameAr: 'ساعة بدون شاشات', weeklyTarget: 6),
        ],
      ),
      HabitTemplatePreset(
        titleEn: 'Spiritual Growth',
        titleAr: 'الجانب الروحي',
        categoryEmoji: '🕊️',
        items: [
          HabitTemplateItem(nameEn: 'Daily Prayers', nameAr: 'الصلوات في وقتها', weeklyTarget: 7),
          HabitTemplateItem(nameEn: 'Read Holy Text', nameAr: 'ورد القراءة اليومي', weeklyTarget: 7),
          HabitTemplateItem(nameEn: 'Morning & Evening Azkar', nameAr: 'أذكار الصباح والمساء', weeklyTarget: 7),
          HabitTemplateItem(nameEn: 'Gratitude Reflection', nameAr: 'تأمل النعم والحمد', weeklyTarget: 7),
        ],
      ),
    ];
  }
}
