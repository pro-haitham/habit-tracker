import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'controllers/habit_tracker_provider.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Disable network font fetching to guarantee 100% offline functionality
  GoogleFonts.config.allowRuntimeFetching = false;

  // Attempt Firebase initialization with DefaultFirebaseOptions
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init note: $e');
  }

  final provider = HabitTrackerProvider();
  await provider.loadSettings();

  runApp(HabitTrackerApp(provider: provider));
}

class HabitTrackerApp extends StatelessWidget {
  final HabitTrackerProvider? provider;

  const HabitTrackerApp({super.key, this.provider});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HabitTrackerProvider>(
      create: (_) => provider ?? HabitTrackerProvider(),
      child: Consumer<HabitTrackerProvider>(
        builder: (context, activeProvider, child) {
          final themeColors = activeProvider.themeColors;

          return MaterialApp(
            title: 'Habit Tracker',
            debugShowCheckedModeBanner: false,
            locale: activeProvider.locale,
            supportedLocales: const [
              Locale('en'),
              Locale('ar'),
            ],
            localizationsDelegates: const [
              AppLocalizationsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: ThemeData(
              useMaterial3: true,
              scaffoldBackgroundColor: themeColors.backgroundColor,
              colorScheme: ColorScheme.fromSeed(
                seedColor: themeColors.textColor,
                primary: themeColors.textColor,
                surface: themeColors.backgroundColor,
              ),
              textTheme: ThemeData.light().textTheme.apply(
                    bodyColor: themeColors.textColor,
                    displayColor: themeColors.textColor,
                    fontFamily: 'serif',
                  ),
            ),
            home: activeProvider.hasCompletedOnboarding
                ? const HomeScreen()
                : const OnboardingScreen(),
          );
        },
      ),
    );
  }
}
