import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../controllers/habit_tracker_provider.dart';
import '../models/app_settings.dart';
import '../l10n/app_localizations.dart';
import '../widgets/dashed_pill_header.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final bool isModal;

  const OnboardingScreen({super.key, this.isModal = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  // Selected values
  int _selectedFirstDay = DateTime.saturday; // 6 = Sat, 7 = Sun, 1 = Mon
  int _selectedGoalWeeks = 4; // 1, 3, 4, 9
  AppThemeMode _selectedTheme = AppThemeMode.warmBeige;

  @override
  void initState() {
    super.initState();
    final provider = context.read<HabitTrackerProvider>();
    _selectedFirstDay = provider.firstDayOfWeek;
    _selectedGoalWeeks = provider.habitGoalWeeks;
    _selectedTheme = provider.themeMode;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    HapticFeedback.selectionClick();
    if (_currentStep < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousStep() {
    HapticFeedback.selectionClick();
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
      );
    }
  }

  Future<void> _completeOnboarding() async {
    HapticFeedback.mediumImpact();
    final provider = context.read<HabitTrackerProvider>();
    await provider.setFirstDayOfWeek(_selectedFirstDay);
    await provider.setHabitGoalWeeks(_selectedGoalWeeks);
    await provider.setThemeMode(_selectedTheme);
    await provider.setHasCompletedOnboarding(true);

    if (!mounted) return;
    if (widget.isModal) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitTrackerProvider>();
    final themeColors = ThemeColors.get(_selectedTheme);
    final l10n = AppLocalizations.of(context);

    return Directionality(
      textDirection: l10n.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        color: themeColors.backgroundColor,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                // Top Progress Bar Row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                  child: Row(
                    children: [
                      if (_currentStep > 0)
                        IconButton(
                          icon: Icon(Icons.arrow_back, color: themeColors.textColor),
                          onPressed: _previousStep,
                        )
                      else if (widget.isModal)
                        IconButton(
                          icon: Icon(Icons.close, color: themeColors.textColor),
                          onPressed: () => Navigator.pop(context),
                        )
                      else
                        const SizedBox(width: 48),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (_currentStep + 1) / 3,
                            minHeight: 6,
                            backgroundColor: themeColors.outlineColor.withValues(alpha: 0.2),
                            color: themeColors.textColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${_currentStep + 1}/3',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: themeColors.textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                // PageView Steps
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (idx) {
                      setState(() => _currentStep = idx);
                    },
                    children: [
                      _buildStep1FirstDay(themeColors, l10n),
                      _buildStep2HabitGoal(themeColors, l10n),
                      _buildStep3ThemeVibe(themeColors, l10n, provider),
                    ],
                  ),
                ),
                // Bottom Action Button
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColors.textColor,
                        foregroundColor: themeColors.backgroundColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 2,
                      ),
                      onPressed: _nextStep,
                      child: Text(
                        _currentStep == 2
                            ? (l10n.isArabic ? 'ابدأ تتبع عاداتك' : 'Start Tracking')
                            : (l10n.isArabic ? 'التالي' : 'Next'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'serif',
                          color: themeColors.backgroundColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Step 1: First Day of Week ---
  Widget _buildStep1FirstDay(ThemeColors themeColors, AppLocalizations l10n) {
    final days = DashedPillHeader.getDaysForStart(_selectedFirstDay, isArabic: l10n.isArabic);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Text(
            l10n.isArabic ? 'متى يبدأ أسبوعك؟' : 'When does your week start?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontFamily: 'serif',
              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
              color: themeColors.textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.isArabic
                ? 'اختر اليوم الأول لتنظيم كرت الأسابيع بشكل يريحك'
                : 'Choose your week start day to format your planner rows.',
            style: TextStyle(
              fontSize: 13,
              color: themeColors.textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          // Live Interactive Day Bar Preview
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: themeColors.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Text(
                  l10n.isArabic ? 'معاينة الترتيب الأسبوعي' : 'Live Week Layout Preview',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: themeColors.textColor.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Row(
                    key: ValueKey('days_bar_$_selectedFirstDay'),
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: List.generate(7, (i) {
                      final isFirst = (i == 0);
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: isFirst ? themeColors.textColor : themeColors.backgroundColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isFirst ? themeColors.textColor : themeColors.outlineColor.withValues(alpha: 0.3),
                            width: isFirst ? 1.8 : 1.0,
                          ),
                        ),
                        child: Text(
                          days[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isFirst ? FontWeight.bold : FontWeight.normal,
                            color: isFirst ? themeColors.backgroundColor : themeColors.textColor,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Option Cards
          _buildChoiceCard(
            title: l10n.isArabic ? 'السبت' : 'Saturday',
            subtitle: l10n.isArabic ? 'شائع في الشرق الأوسط' : 'Standard Middle East start',
            selected: _selectedFirstDay == DateTime.saturday,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedFirstDay = DateTime.saturday);
            },
          ),
          const SizedBox(height: 10),
          _buildChoiceCard(
            title: l10n.isArabic ? 'الأحد' : 'Sunday',
            subtitle: l10n.isArabic ? 'شائع عالمياً وفي أمريكا' : 'Standard North America start',
            selected: _selectedFirstDay == DateTime.sunday,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedFirstDay = DateTime.sunday);
            },
          ),
          const SizedBox(height: 10),
          _buildChoiceCard(
            title: l10n.isArabic ? 'الإثنين' : 'Monday',
            subtitle: l10n.isArabic ? 'شائع في أوروبا والعمل' : 'Standard ISO / European work start',
            selected: _selectedFirstDay == DateTime.monday,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedFirstDay = DateTime.monday);
            },
          ),
        ],
      ),
    );
  }

  // --- Step 2: Habit Goal Weeks ---
  Widget _buildStep2HabitGoal(ThemeColors themeColors, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Text(
            l10n.isArabic ? 'كم مدة التزامك بالعادة؟' : 'How long do you want a habit to stick?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontFamily: 'serif',
              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
              color: themeColors.textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.isArabic
                ? 'حدد الهدف الذي تريد تحقيقه لتتبع إنجازك بوضوح'
                : 'Select your target consistency goal for visual streaks.',
            style: TextStyle(
              fontSize: 13,
              color: themeColors.textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 20),
          // Expanding Live Heatmap Animation Preview
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: themeColors.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Text(
                  '${_selectedGoalWeeks * 7} Days Goal Grid',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: themeColors.textColor.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(min(6, _selectedGoalWeeks), (w) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3.0),
                        child: Column(
                          children: List.generate(7, (d) {
                            final lit = (w * 7 + d) % 2 == 0;
                            return Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.symmetric(vertical: 2.0),
                              decoration: BoxDecoration(
                                color: lit ? const Color(0xFF73B8A7) : themeColors.textColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            );
                          }),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildChoiceCard(
            title: l10n.isArabic ? 'أسبوع واحد (٧ أيام)' : '1 Week (7 Days)',
            subtitle: l10n.isArabic ? 'تحدي سريع ومباشر' : 'Quick Sprint — Short target',
            selected: _selectedGoalWeeks == 1,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedGoalWeeks = 1);
            },
          ),
          const SizedBox(height: 8),
          _buildChoiceCard(
            title: l10n.isArabic ? '٣ أسابيع (٢١ يوم)' : '3 Weeks (21 Days)',
            subtitle: l10n.isArabic ? 'بناء الزخم الأولي' : 'Build Momentum — Science habit formation',
            selected: _selectedGoalWeeks == 3,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedGoalWeeks = 3);
            },
          ),
          const SizedBox(height: 8),
          _buildChoiceCard(
            title: l10n.isArabic ? 'شهر كامل (٤ أسابيع)' : '1 Month (4 Weeks)',
            subtitle: l10n.isArabic ? 'روتين شهري متكامل' : 'Solid Routine — Standard monthly planner',
            selected: _selectedGoalWeeks == 4,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedGoalWeeks = 4);
            },
          ),
          const SizedBox(height: 8),
          _buildChoiceCard(
            title: l10n.isArabic ? '٩ أسابيع+ (٦٦ يوم)' : '9+ Weeks (66 Days)',
            subtitle: l10n.isArabic ? 'تحويل العادة لأسلوب حياة' : 'Lifestyle Lock-in — Complete habit automation',
            selected: _selectedGoalWeeks == 9,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedGoalWeeks = 9);
            },
          ),
        ],
      ),
    );
  }

  // --- Step 3: Theme / Vibe ---
  Widget _buildStep3ThemeVibe(ThemeColors themeColors, AppLocalizations l10n, HabitTrackerProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Text(
            l10n.isArabic ? 'اختر نمط الورق المفضل لديك' : 'Pick your stationery vibe',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontFamily: 'serif',
              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
              color: themeColors.textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.isArabic
                ? 'يتغير المظهر مباشرةً لتجربة الشاشة الكاملة'
                : 'The screen morphs instantly to preview your chosen paper style.',
            style: TextStyle(
              fontSize: 13,
              color: themeColors.textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          _buildChoiceCard(
            title: 'Warm Beige',
            subtitle: l10n.isArabic ? 'ورق بيج دافئ ومريح للعين' : 'Warm paper aesthetic',
            selected: _selectedTheme == AppThemeMode.warmBeige,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedTheme = AppThemeMode.warmBeige);
            },
          ),
          const SizedBox(height: 10),
          _buildChoiceCard(
            title: 'Dot-Grid Cream',
            subtitle: l10n.isArabic ? 'ورق تنقيط المفكرات العصرية' : 'Modern bullet journal dot grid',
            selected: _selectedTheme == AppThemeMode.dotGridCream,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedTheme = AppThemeMode.dotGridCream);
            },
          ),
          const SizedBox(height: 10),
          _buildChoiceCard(
            title: 'Sage Paper',
            subtitle: l10n.isArabic ? 'لون عشبي هادئ ومريح' : 'Soft soothing sage tint',
            selected: _selectedTheme == AppThemeMode.sagePaper,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedTheme = AppThemeMode.sagePaper);
            },
          ),
          const SizedBox(height: 10),
          _buildChoiceCard(
            title: 'Warm Charcoal',
            subtitle: l10n.isArabic ? 'نمط داكن وفخم مريح ليلاً' : 'Elegant dark mode stationery',
            selected: _selectedTheme == AppThemeMode.warmCharcoal,
            themeColors: themeColors,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedTheme = AppThemeMode.warmCharcoal);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceCard({
    required String title,
    required String subtitle,
    required bool selected,
    required ThemeColors themeColors,
    required VoidCallback onTap,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      child: Material(
        color: selected ? themeColors.textColor : themeColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? themeColors.textColor : themeColors.outlineColor.withValues(alpha: 0.3),
                width: selected ? 2.0 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'serif',
                          color: selected ? themeColors.backgroundColor : themeColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: selected
                              ? themeColors.backgroundColor.withValues(alpha: 0.8)
                              : themeColors.textColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected ? themeColors.backgroundColor : themeColors.textColor.withValues(alpha: 0.4),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int min(int a, int b) => a < b ? a : b;
}
