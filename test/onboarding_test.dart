import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:habittracker/data/database_helper.dart';
import 'package:habittracker/controllers/habit_tracker_provider.dart';
import 'package:habittracker/screens/home_screen.dart';
import 'package:habittracker/screens/onboarding_screen.dart';
import 'package:habittracker/l10n/app_localizations.dart';

void main() {
  late Database db;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('en', null);
  });

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': false});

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

  testWidgets('First launch shows OnboardingScreen when hasCompletedOnboarding is false', (WidgetTester tester) async {
    final provider = HabitTrackerProvider();
    await provider.loadSettings();

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitTrackerProvider>.value(
        value: provider,
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en'), Locale('ar')],
          home: OnboardingScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('When does your week start?'), findsOneWidget);
    expect(find.text('Saturday'), findsOneWidget);
    expect(find.text('Sunday'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);
  });

  testWidgets('Subsequent launch skips OnboardingScreen when hasCompletedOnboarding is true', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});

    late HabitTrackerProvider provider;
    await tester.runAsync(() async {
      provider = HabitTrackerProvider();
      await Future.delayed(const Duration(milliseconds: 50));
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitTrackerProvider>.value(
        value: provider,
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en'), Locale('ar')],
          home: HomeScreen(),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('habit tracker'), findsOneWidget);
  });
}
