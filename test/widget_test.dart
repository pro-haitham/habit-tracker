import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:habittracker/data/database_helper.dart';
import 'package:habittracker/controllers/habit_tracker_provider.dart';
import 'package:habittracker/models/app_settings.dart';
import 'package:habittracker/screens/home_screen.dart';
import 'package:habittracker/widgets/dashed_pill_header.dart';
import 'package:habittracker/widgets/day_circle.dart';
import 'package:habittracker/widgets/habit_templates_sheet.dart';
import 'package:habittracker/l10n/app_localizations.dart';

void main() {
  late Database db;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en', null);
  });

  setUp(() async {
    db = await openDatabase(
      inMemoryDatabasePath,
      version: 4,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            month_key TEXT NOT NULL,
            week_number INTEGER NOT NULL,
            habit_name TEXT NOT NULL,
            sort_order INTEGER NOT NULL,
            completions TEXT NOT NULL,
            weekly_target INTEGER NOT NULL DEFAULT 7,
            reminder_hour INTEGER,
            reminder_minute INTEGER
          )
        ''');

        await database.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
    DatabaseHelper.setTestDatabase(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('DashedPillHeader renders Week title and day headers', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DashedPillHeader(weekNumber: 1),
        ),
      ),
    );

    expect(find.text('Week 1'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    expect(find.text('Wed'), findsOneWidget);
    expect(find.text('Thu'), findsOneWidget);
    expect(find.text('Fri'), findsOneWidget);
    expect(find.text('Sat'), findsOneWidget);
  });

  testWidgets('DayCircle toggles check icon when completed', (WidgetTester tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DayCircle(
            dayState: 1, // 1 = completed
            accentColor: const Color(0xFFE88D96),
            onTap: () {
              tapped = true;
            },
            onLongPress: () {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.byType(DayCircle));
    expect(tapped, isTrue);
  });

  testWidgets('HomeScreen loads and renders on narrow 360x800 phone viewport with visible settings icon', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late HabitTrackerProvider provider;

    await tester.runAsync(() async {
      provider = HabitTrackerProvider();
      await Future.delayed(const Duration(milliseconds: 50));
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitTrackerProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('habit tracker'), findsOneWidget);
    expect(find.textContaining('Month:'), findsOneWidget);
    expect(find.text('Week 1'), findsOneWidget);

    final settingsFinder = find.byKey(const ValueKey('settings_icon_button'));
    expect(settingsFinder, findsOneWidget);

    await tester.tap(settingsFinder);
    await tester.pumpAndSettle();

    expect(find.text('Stationery Settings'), findsOneWidget);
  });

  testWidgets('HabitTemplatesSheet renders cleanly on 360x800 viewport with zero overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ar')],
        home: Scaffold(
          body: HabitTemplatesSheet(
            themeColors: ThemeColors.get(AppThemeMode.warmBeige),
            onApplyTemplate: (items, applyToAll) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Habit Templates'), findsOneWidget);
    expect(find.text('Current Week'), findsAtLeastNWidgets(1));
    expect(find.text('All Weeks'), findsAtLeastNWidgets(1));
  });
}
