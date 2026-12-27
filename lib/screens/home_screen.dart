import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../controllers/habit_tracker_provider.dart';
import '../models/app_settings.dart';
import '../l10n/app_localizations.dart';
import '../widgets/week_section.dart';
import '../widgets/dashed_underline.dart';
import '../widgets/dot_grid_painter.dart';
import '../widgets/monthly_notes_widget.dart';
import '../widgets/monthly_stats_sheet.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/habit_templates_sheet.dart';
import '../widgets/account_sync_sheet.dart';
import '../widgets/app_lock_screen.dart';
import '../services/pdf_export_service.dart';
import '../services/backup_service.dart';
import '../services/security_service.dart';
import '../services/cloud_auth_service.dart';
import '../services/cloud_sync_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _showMonthPicker(BuildContext context, HabitTrackerProvider provider) async {
    int selectedYear = provider.activeMonth.year;
    final themeColors = provider.themeColors;

    await showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final months = [
              'January', 'February', 'March', 'April', 'May', 'June',
              'July', 'August', 'September', 'October', 'November', 'December'
            ];

            return AlertDialog(
              backgroundColor: themeColors.cardBackground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.0),
                side: BorderSide(color: themeColors.outlineColor, width: 1.2),
              ),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left, color: themeColors.textColor),
                    onPressed: () {
                      setState(() {
                        selectedYear--;
                      });
                    },
                  ),
                  Text(
                    '$selectedYear',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: themeColors.textColor,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right, color: themeColors.textColor),
                    onPressed: () {
                      setState(() {
                        selectedYear++;
                      });
                    },
                  ),
                ],
              ),
              content: SizedBox(
                width: 280,
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 2.2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: 12,
                  itemBuilder: (context, index) {
                    final mIndex = index + 1;
                    final isSelected = (mIndex == provider.activeMonth.month && selectedYear == provider.activeMonth.year);

                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        provider.setMonth(DateTime(selectedYear, mIndex, 1));
                        Navigator.pop(dialogContext);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? themeColors.textColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: themeColors.textColor,
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          months[index].substring(0, 3),
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? themeColors.backgroundColor : themeColors.textColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleExportBackup(BuildContext context) async {
    final controller = TextEditingController();
    final passphrase = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter an optional passphrase to encrypt your backup file:'),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Passphrase (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Export'),
          ),
        ],
      ),
    );

    if (passphrase != null) {
      try {
        String jsonStr = await BackupService.generateBackupJson();
        if (passphrase.isNotEmpty) {
          jsonStr = await SecurityService.encryptBackupAes256Gcm(jsonStr, passphrase);
        }

        await SharePlus.instance.share(
          ShareParams(
            text: jsonStr,
            subject: 'habit_tracker_backup.json',
          ),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Export error: $e')),
          );
        }
      }
    }
  }

  Future<void> _handleImportBackup(BuildContext context, HabitTrackerProvider provider) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (files.isNotEmpty) {
        String content = await files.first.xFile.readAsString();
        final controller = TextEditingController();

        if (content.contains('"encrypted":true')) {
          if (!context.mounted) return;
          final passphrase = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Encrypted Backup'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Enter the passphrase for this backup:'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'Passphrase',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, controller.text),
                  child: const Text('Restore'),
                ),
              ],
            ),
          );

          if (passphrase == null || passphrase.isEmpty) return;
          content = await SecurityService.decryptBackupAes256Gcm(content, passphrase);
        }

        await BackupService.restoreBackupJson(content);
        await provider.loadHabits();
        await provider.loadSettings();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Backup restored successfully!')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore error: $e')),
        );
      }
    }
  }

  Widget _buildSyncIcon(ThemeColors themeColors, BuildContext context) {
    final user = CloudAuthService.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    final status = CloudSyncService.instance.status;

    Widget iconWidget;
    switch (status) {
      case SyncStatus.syncing:
        iconWidget = SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: themeColors.textColor,
          ),
        );
        break;
      case SyncStatus.offline:
        iconWidget = Icon(Icons.cloud_off_outlined, color: themeColors.textColor, size: 18);
        break;
      case SyncStatus.synced:
      default:
        iconWidget = Icon(Icons.cloud_done_outlined, color: themeColors.textColor, size: 18);
        break;
    }

    return IconButton(
      icon: iconWidget,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      visualDensity: VisualDensity.compact,
      onPressed: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const AccountSyncSheet(),
        );
      },
    );
  }

  Widget _buildMonthSelector(BuildContext context, HabitTrackerProvider provider, ThemeColors themeColors, AppLocalizations l10n) {
    return GestureDetector(
      onTap: () => _showMonthPicker(context, provider),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            l10n.translate('month_label'),
            style: TextStyle(
              fontSize: 13.5,
              fontFamily: 'serif',
              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
              fontWeight: FontWeight.w600,
              color: themeColors.textColor,
            ),
          ),
          const SizedBox(width: 2),
          DashedUnderlineWidget(
            color: themeColors.textColor,
            strokeWidth: 1.2,
            dashWidth: 4.0,
            dashSpace: 3.0,
            bottomPadding: 2.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                provider.activeMonthDisplay,
                style: TextStyle(
                  fontSize: 13.5,
                  fontFamily: 'serif',
                  fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                  fontWeight: FontWeight.w500,
                  color: themeColors.textColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, HabitTrackerProvider provider, ThemeColors themeColors, AppLocalizations l10n) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSyncIcon(themeColors, context),
        IconButton(
          icon: Icon(Icons.insights, color: themeColors.textColor, size: 19),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          visualDensity: VisualDensity.compact,
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: Colors.transparent,
              builder: (_) => MonthlyStatsSheet(
                weeklyHabits: provider.weeklyHabits,
                yearHabits: provider.habits,
                currentYear: provider.activeMonth.year,
                activeMonthDisplay: provider.activeMonthDisplay,
                themeColors: themeColors,
                onSelectMonth: (m) => provider.setMonth(m),
              ),
            );
          },
        ),
        IconButton(
          icon: Icon(Icons.print, color: themeColors.textColor, size: 19),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          visualDensity: VisualDensity.compact,
          onPressed: () {
            PdfExportService.exportAndPrintMonth(
              monthDisplay: provider.activeMonthDisplay,
              weeklyHabits: provider.weeklyHabits,
              notes: provider.currentMonthNotes,
            );
          },
        ),
        IconButton(
          key: const ValueKey('settings_icon_button'),
          icon: Icon(Icons.tune, color: themeColors.textColor, size: 19),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          visualDensity: VisualDensity.compact,
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              enableDrag: true,
              isDismissible: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const SettingsSheet(),
            );
          },
        ),
        SizedBox(
          width: 32,
          height: 32,
          child: PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert,
              color: themeColors.textColor,
              size: 19,
            ),
            padding: EdgeInsets.zero,
            color: themeColors.cardBackground,
            onSelected: (value) async {
              switch (value) {
                case 'apply_tpl':
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => HabitTemplatesSheet(
                      themeColors: themeColors,
                      onApplyTemplate: (items, applyAll) {
                        provider.applyTemplate(items, applyAll);
                      },
                    ),
                  );
                  break;
                case 'copy_prev':
                  await provider.copyFromPreviousMonth();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied habits from previous month')),
                    );
                  }
                  break;
                case 'sync_w1':
                  await provider.syncWeek1ToAllWeeks();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Synced Week 1 habits to all weeks')),
                    );
                  }
                  break;
                case 'clear_month':
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: themeColors.cardBackground,
                      title: const Text('Clear Current Month?'),
                      content: const Text('This will reset all completions for this month.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Clear', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await provider.clearCurrentMonth();
                  }
                  break;
                case 'toggle_w5':
                  await provider.toggleWeek5();
                  break;
                case 'export_backup':
                  await _handleExportBackup(context);
                  break;
                case 'import_backup':
                  await _handleImportBackup(context, provider);
                  break;
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'apply_tpl',
                child: Text(
                  l10n.translate('apply_template'),
                  style: TextStyle(color: themeColors.textColor),
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'copy_prev',
                child: Text(
                  l10n.translate('copy_prev_month'),
                  style: TextStyle(color: themeColors.textColor),
                ),
              ),
              PopupMenuItem<String>(
                value: 'sync_w1',
                child: Text(
                  l10n.translate('sync_w1'),
                  style: TextStyle(color: themeColors.textColor),
                ),
              ),
              PopupMenuItem<String>(
                value: 'clear_month',
                child: Text(
                  l10n.translate('clear_month'),
                  style: TextStyle(color: themeColors.textColor),
                ),
              ),
              PopupMenuItem<String>(
                value: 'toggle_w5',
                child: Text(
                  l10n.translate('toggle_w5'),
                  style: TextStyle(color: themeColors.textColor),
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'export_backup',
                child: Text(
                  l10n.translate('export_backup'),
                  style: TextStyle(color: themeColors.textColor),
                ),
              ),
              PopupMenuItem<String>(
                value: 'import_backup',
                child: Text(
                  l10n.translate('import_backup'),
                  style: TextStyle(color: themeColors.textColor),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitTrackerProvider>();
    final themeColors = provider.themeColors;
    final l10n = AppLocalizations.of(context);

    if (provider.isAppLocked) {
      return AppLockScreen(
        storedPinHash: provider.appLockPinHash,
        themeColors: themeColors,
        onUnlocked: () => provider.unlockApp(),
      );
    }

    final now = DateTime.now();
    final isCurrentMonth = (provider.activeMonth.year == now.year && provider.activeMonth.month == now.month);
    final todayIndex = now.weekday % 7; // 0=Sun..6=Sat
    final currentWeekNumber = ((now.day - 1) ~/ 7) + 1;

    return Directionality(
      textDirection: l10n.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: themeColors.backgroundColor,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: !isCurrentMonth
            ? FloatingActionButton.extended(
                elevation: 2,
                backgroundColor: themeColors.cardBackground,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: themeColors.outlineColor),
                ),
                icon: Icon(Icons.today, color: themeColors.textColor, size: 18),
                label: Text(
                  l10n.translate('jump_to_today'),
                  style: TextStyle(
                    color: themeColors.textColor,
                    fontFamily: 'serif',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () {
                  provider.setMonth(DateTime(now.year, now.month, 1));
                },
              )
            : null,
        body: DotGridBackground(
          enabled: (provider.themeMode == AppThemeMode.dotGridCream),
          child: SafeArea(
            child: provider.isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      color: themeColors.textColor,
                    ),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: SingleChildScrollView(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Section (Responsive for narrow phones < 500px)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final isNarrow = constraints.maxWidth < 500;

                                  if (isNarrow) {
                                    // 2-Row Header Layout on narrow mobile viewports
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                l10n.translate('app_title'),
                                                maxLines: 1,
                                                softWrap: false,
                                                overflow: TextOverflow.clip,
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                  fontFamily: 'serif',
                                                  fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                                                  color: themeColors.textColor,
                                                  letterSpacing: -0.5,
                                                ),
                                              ),
                                            ),
                                            _buildActionButtons(context, provider, themeColors, l10n),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        _buildMonthSelector(context, provider, themeColors, l10n),
                                      ],
                                    );
                                  } else {
                                    // Single-Row Header Layout on wider viewports
                                    return Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            l10n.translate('app_title'),
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w900,
                                              fontFamily: 'serif',
                                              fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                                              color: themeColors.textColor,
                                              letterSpacing: -0.5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        _buildMonthSelector(context, provider, themeColors, l10n),
                                        const SizedBox(width: 8),
                                        _buildActionButtons(context, provider, themeColors, l10n),
                                      ],
                                    );
                                  }
                                },
                              ),
                            ),
                            // Weekly Sections List
                            ...provider.weeklyHabits.entries.map((entry) {
                              final weekNum = entry.key;
                              final habits = entry.value;

                              final highlightedIndex = (isCurrentMonth && weekNum == currentWeekNumber) ? todayIndex : -1;

                              bool isWeek100 = false;
                              final validHabits = habits.where((h) => h.habitName.trim().isNotEmpty).toList();
                              if (validHabits.isNotEmpty) {
                                isWeek100 = validHabits.every((h) {
                                  final done = h.completions.where((c) => c == 1).length;
                                  final skipped = h.completions.where((c) => c == 2).length;
                                  return done >= (h.weeklyTarget - skipped);
                                });
                              }

                              return WeekSection(
                                weekNumber: weekNum,
                                habits: habits,
                                isCurrentMonth: isCurrentMonth,
                                highlightedDayIndex: highlightedIndex,
                                markStyle: provider.markStyle,
                                palette: provider.weekPalette,
                                isCompleted100: isWeek100,
                                soundEnabled: provider.soundEnabled,
                                textColor: themeColors.textColor,
                                isDark: themeColors.isDark,
                                firstDayOfWeek: provider.firstDayOfWeek,
                                onUpdateHabitName: (habit, newName, remHour, remMin) {
                                  provider.updateHabitName(habit, newName, reminderHour: remHour, reminderMinute: remMin);
                                  CloudSyncService.instance.pushMonthDataDebounced(
                                    monthKey: provider.activeMonthKey,
                                    habits: provider.habits,
                                    notes: provider.currentMonthNotes,
                                  );
                                },
                                onToggleCompletion: (habit, dayIndex) {
                                  provider.toggleCompletion(habit, dayIndex);
                                  CloudSyncService.instance.pushMonthDataDebounced(
                                    monthKey: provider.activeMonthKey,
                                    habits: provider.habits,
                                    notes: provider.currentMonthNotes,
                                  );
                                },
                                onToggleSkipped: (habit, dayIndex) {
                                  provider.toggleSkipped(habit, dayIndex);
                                  CloudSyncService.instance.pushMonthDataDebounced(
                                    monthKey: provider.activeMonthKey,
                                    habits: provider.habits,
                                    notes: provider.currentMonthNotes,
                                  );
                                },
                                onWeeklyTargetChanged: (habit, target) {
                                  provider.updateWeeklyTarget(habit, target);
                                  CloudSyncService.instance.pushMonthDataDebounced(
                                    monthKey: provider.activeMonthKey,
                                    habits: provider.habits,
                                    notes: provider.currentMonthNotes,
                                  );
                                },
                                onReorderHabits: (oldIdx, newIdx) {
                                  provider.reorderHabits(weekNum, oldIdx, newIdx);
                                  CloudSyncService.instance.pushMonthDataDebounced(
                                    monthKey: provider.activeMonthKey,
                                    habits: provider.habits,
                                    notes: provider.currentMonthNotes,
                                  );
                                },
                                onDeleteHabit: (habit) async {
                                  final deleted = await provider.deleteHabit(habit);
                                  CloudSyncService.instance.pushMonthDataDebounced(
                                    monthKey: provider.activeMonthKey,
                                    habits: provider.habits,
                                    notes: provider.currentMonthNotes,
                                  );
                                  if (deleted != null && context.mounted) {
                                    ScaffoldMessenger.of(context).clearSnackBars();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Deleted "${habit.habitName.isEmpty ? 'Habit' : habit.habitName}"'),
                                        duration: const Duration(seconds: 4),
                                        action: SnackBarAction(
                                          label: 'Undo',
                                          textColor: const Color(0xFF73B8A7),
                                          onPressed: () {
                                            provider.undoDelete();
                                            CloudSyncService.instance.pushMonthDataDebounced(
                                              monthKey: provider.activeMonthKey,
                                              habits: provider.habits,
                                              notes: provider.currentMonthNotes,
                                            );
                                          },
                                        ),
                                      ),
                                    );
                                  }
                                },
                                onAddHabit: () {
                                  provider.addHabit(weekNum);
                                  CloudSyncService.instance.pushMonthDataDebounced(
                                    monthKey: provider.activeMonthKey,
                                    habits: provider.habits,
                                    notes: provider.currentMonthNotes,
                                  );
                                },
                              );
                            }),
                            // Monthly Notes Margin
                            MonthlyNotesWidget(
                              notes: provider.currentMonthNotes,
                              textColor: themeColors.textColor,
                              onNotesChanged: (val) {
                                provider.saveNotes(val);
                                CloudSyncService.instance.pushMonthDataDebounced(
                                  monthKey: provider.activeMonthKey,
                                  habits: provider.habits,
                                  notes: provider.currentMonthNotes,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
