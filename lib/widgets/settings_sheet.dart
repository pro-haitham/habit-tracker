import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/habit_tracker_provider.dart';
import '../models/app_settings.dart';
import '../l10n/app_localizations.dart';
import '../screens/onboarding_screen.dart';
import '../services/notification_service.dart';
import 'account_sync_sheet.dart';

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key});

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  int _pendingAlarmsCount = 0;
  String _nextAlarmInfo = '';
  bool _canExactAlarms = true;

  @override
  void initState() {
    super.initState();
    _loadAlarmDiagnostics();
  }

  Future<void> _loadAlarmDiagnostics() async {
    final count = await NotificationService.instance.getPendingAlarmsCount();
    final alarms = await NotificationService.instance.getScheduledAlarmsSummary();
    final canExact = await NotificationService.instance.canScheduleExactAlarms();

    String nextInfo = '';
    if (alarms.isNotEmpty) {
      alarms.sort((a, b) {
        final tA = (a['triggerAtMillis'] as num?)?.toInt() ?? 0;
        final tB = (b['triggerAtMillis'] as num?)?.toInt() ?? 0;
        return tA.compareTo(tB);
      });
      final first = alarms.first;
      final title = first['title'] as String? ?? 'Habit';
      final h = (first['hour'] as num?)?.toInt() ?? 0;
      final m = (first['minute'] as num?)?.toInt() ?? 0;
      final hStr = h.toString().padLeft(2, '0');
      final mStr = m.toString().padLeft(2, '0');
      nextInfo = '(Next: $title at $hStr:$mStr)';
    }

    if (mounted) {
      setState(() {
        _pendingAlarmsCount = count;
        _nextAlarmInfo = nextInfo;
        _canExactAlarms = canExact;
      });
    }
  }

  Future<void> _showPinSetupDialog(BuildContext context, HabitTrackerProvider provider) async {
    final controller = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context).translate('set_pin')),
        content: TextField(
          controller: controller,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(
            hintText: '4-digit PIN',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (pin != null && pin.length == 4) {
      await provider.setAppLockEnabled(true, pin: pin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitTrackerProvider>();
    final themeColors = provider.themeColors;
    final l10n = AppLocalizations.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: themeColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle bar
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
              const SizedBox(height: 12),
              // Header Row with Title and Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.translate('settings_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'serif',
                        fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                        color: themeColors.textColor,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: themeColors.textColor, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Personalize Setup Button
                      Material(
                        color: themeColors.backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const OnboardingScreen(isModal: true),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.2)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.auto_awesome, color: themeColors.textColor),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Personalize Setup',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: themeColors.textColor,
                                        ),
                                      ),
                                      Text(
                                        'Re-configure week start, goal duration & theme',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: themeColors.textColor.withValues(alpha: 0.7),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right, color: themeColors.textColor),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Cloud Sync Section Button
                      Material(
                        color: themeColors.backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.pop(context);
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              useSafeArea: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => const AccountSyncSheet(),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.2)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.cloud_sync_outlined, color: themeColors.textColor),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Account & Cloud Sync',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: themeColors.textColor,
                                        ),
                                      ),
                                      Text(
                                        'Sync habits across multiple devices (Optional)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: themeColors.textColor.withValues(alpha: 0.7),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right, color: themeColors.textColor),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Paper Themes Section
                      Text(
                        l10n.translate('paper_theme'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: themeColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildThemeChip(context, provider, AppThemeMode.warmBeige, 'Warm Beige'),
                          _buildThemeChip(context, provider, AppThemeMode.dotGridCream, 'Dot-Grid Cream'),
                          _buildThemeChip(context, provider, AppThemeMode.sagePaper, 'Sage Paper'),
                          _buildThemeChip(context, provider, AppThemeMode.warmCharcoal, 'Warm Charcoal'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Week Palette Section
                      Text(
                        l10n.translate('week_palette'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: themeColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildPaletteChip(context, provider, WeekPalette.classic, 'Classic'),
                          _buildPaletteChip(context, provider, WeekPalette.earthTones, 'Earth Tones'),
                          _buildPaletteChip(context, provider, WeekPalette.matchaCream, 'Matcha & Cream'),
                          _buildPaletteChip(context, provider, WeekPalette.monochrome, 'Monochrome'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Language Switcher
                      Text(
                        l10n.translate('language'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: themeColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('English'),
                            selected: provider.locale.languageCode == 'en',
                            selectedColor: themeColors.textColor,
                            backgroundColor: themeColors.backgroundColor,
                            labelStyle: TextStyle(
                              color: provider.locale.languageCode == 'en' ? themeColors.backgroundColor : themeColors.textColor,
                              fontSize: 12,
                            ),
                            onSelected: (_) => provider.setLocale(const Locale('en')),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('العربية'),
                            selected: provider.locale.languageCode == 'ar',
                            selectedColor: themeColors.textColor,
                            backgroundColor: themeColors.backgroundColor,
                            labelStyle: TextStyle(
                              color: provider.locale.languageCode == 'ar' ? themeColors.backgroundColor : themeColors.textColor,
                              fontSize: 12,
                            ),
                            onSelected: (_) => provider.setLocale(const Locale('ar')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Mark Style Section
                      Text(
                        l10n.translate('check_mark_style'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: themeColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildMarkChip(context, provider, MarkStyle.pastelFill, label: 'Pastel Fill'),
                          _buildMarkChip(
                            context,
                            provider,
                            MarkStyle.handDrawnCheck,
                            label: 'Hand Check',
                            icon: Icons.check,
                          ),
                          _buildMarkChip(
                            context,
                            provider,
                            MarkStyle.cross,
                            label: 'Cross',
                            icon: Icons.close,
                          ),
                          _buildMarkChip(context, provider, MarkStyle.solidDot, label: 'Solid Dot'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Pen Sound Toggle
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.translate('pen_sound'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: themeColors.textColor,
                          ),
                        ),
                        subtitle: Text(
                          l10n.translate('pen_sound_sub'),
                          style: TextStyle(
                            fontSize: 12,
                            color: themeColors.textColor.withValues(alpha: 0.7),
                          ),
                        ),
                        value: provider.soundEnabled,
                        activeThumbColor: const Color(0xFF73B8A7),
                        onChanged: (val) => provider.setSoundEnabled(val),
                      ),
                      const SizedBox(height: 8),
                      // App Lock Toggle
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.translate('app_lock'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: themeColors.textColor,
                          ),
                        ),
                        subtitle: Text(
                          l10n.translate('app_lock_sub'),
                          style: TextStyle(
                            fontSize: 12,
                            color: themeColors.textColor.withValues(alpha: 0.7),
                          ),
                        ),
                        value: provider.appLockEnabled,
                        activeThumbColor: const Color(0xFF73B8A7),
                        onChanged: (val) async {
                          if (val) {
                            await _showPinSetupDialog(context, provider);
                          } else {
                            await provider.setAppLockEnabled(false);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      // Notifications Toggle & Time Picker
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.translate('daily_reminders'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: themeColors.textColor,
                          ),
                        ),
                        subtitle: Text(
                          l10n.translate('daily_reminders_sub'),
                          style: TextStyle(
                            fontSize: 12,
                            color: themeColors.textColor.withValues(alpha: 0.7),
                          ),
                        ),
                        value: provider.notificationEnabled,
                        activeThumbColor: const Color(0xFF73B8A7),
                        onChanged: (val) => provider.setNotificationEnabled(val),
                      ),
                      if (provider.notificationEnabled) ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            l10n.translate('reminder_time'),
                            style: TextStyle(
                              fontSize: 13,
                              color: themeColors.textColor,
                            ),
                          ),
                          trailing: TextButton(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: provider.reminderTime,
                              );
                              if (picked != null) {
                                await provider.setReminderTime(picked);
                              }
                            },
                            child: Text(
                              provider.reminderTime.format(context),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: themeColors.textColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            icon: Icon(Icons.notifications_active, size: 16, color: themeColors.textColor),
                            label: Text(
                              'Test Notification (5s)',
                              style: TextStyle(color: themeColors.textColor, fontSize: 12),
                            ),
                            onPressed: () async {
                              await NotificationService.instance.showTestNotification5s();
                              await _loadAlarmDiagnostics();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Native test alarm scheduled in 5 seconds!')),
                                );
                              }
                            },
                          ),
                          Text(
                            'Scheduled: $_pendingAlarmsCount $_nextAlarmInfo',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: themeColors.textColor.withValues(alpha: 0.7),
                            ),
                          ),
                          if (!_canExactAlarms)
                            TextButton.icon(
                              icon: const Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFC28C2C)),
                              label: const Text(
                                'Enable Exact Alarms',
                                style: TextStyle(fontSize: 11, color: Color(0xFFC28C2C), fontWeight: FontWeight.bold),
                              ),
                              onPressed: () async {
                                await NotificationService.instance.openExactAlarmSettings();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeChip(
    BuildContext context,
    HabitTrackerProvider provider,
    AppThemeMode mode,
    String label,
  ) {
    final isSelected = (provider.themeMode == mode);
    final themeColors = provider.themeColors;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: themeColors.textColor,
      backgroundColor: themeColors.backgroundColor,
      labelStyle: TextStyle(
        color: isSelected ? themeColors.backgroundColor : themeColors.textColor,
        fontSize: 12,
        fontFamily: 'serif',
      ),
      onSelected: (_) => provider.setThemeMode(mode),
    );
  }

  Widget _buildPaletteChip(
    BuildContext context,
    HabitTrackerProvider provider,
    WeekPalette palette,
    String label,
  ) {
    final isSelected = (provider.weekPalette == palette);
    final themeColors = provider.themeColors;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: themeColors.textColor,
      backgroundColor: themeColors.backgroundColor,
      labelStyle: TextStyle(
        color: isSelected ? themeColors.backgroundColor : themeColors.textColor,
        fontSize: 12,
        fontFamily: 'serif',
      ),
      onSelected: (_) => provider.setWeekPalette(palette),
    );
  }

  Widget _buildMarkChip(
    BuildContext context,
    HabitTrackerProvider provider,
    MarkStyle style, {
    required String label,
    IconData? icon,
  }) {
    final isSelected = (provider.markStyle == style);
    final themeColors = provider.themeColors;
    final chipTextColor = isSelected ? themeColors.backgroundColor : themeColors.textColor;

    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(
              icon,
              size: 14,
              color: chipTextColor,
            ),
          ],
        ],
      ),
      selected: isSelected,
      selectedColor: themeColors.textColor,
      backgroundColor: themeColors.backgroundColor,
      labelStyle: TextStyle(
        color: chipTextColor,
        fontSize: 12,
        fontFamily: 'serif',
      ),
      onSelected: (_) => provider.setMarkStyle(style),
    );
  }
}
