# Project Context & Handoff Documentation

This document serves as the single source of truth for the **Flutter Habit Tracker** repository (`E:\projects\flutter\habittracker`). All details in this document are strictly based on the codebase implementation.

---

## 1. Project Overview & Goals

- **Application Description:** An offline-first Flutter Android Habit Tracker designed with a warm, minimalist stationery aesthetic (Warm Beige `#FAF7F2`, Dot-Grid Cream, Sage Paper, and Warm Charcoal).
- **Core Functionality:**
  - **Bilingual English & Arabic (RTL):** Full offline localization via `AppLocalizationsDelegate` (`lib/l10n/app_localizations.dart`).
  - **3-State Completion Checkboxes:** 0 = Empty, 1 = Completed (accent fill / check / cross / dot), 2 = Skipped (rest day / dash).
  - **Weekly Targets & Streaks:** Configurable frequency targets (1x to 7x/week) with target badges and streak tracking.
  - **Drag-to-Reorder:** Reorderable habit rows per week with persistent SQLite sort orders.
  - **Interactive 3-Step Onboarding:** Animated first-time setup (`lib/screens/onboarding_screen.dart`) customizes Week Start Day (Saturday, Sunday, Monday with live day-reordering preview), Habit Commitment Duration (1w, 3w, 1m, 9w+ with live expanding dot-grid heatmap), and Visual Theme (with live full-screen color morphing).
  - **Automatic Time Extraction & Native AlarmManager Reminders:** `TimeParser` (`lib/utils/time_parser.dart`) automatically detects 12h/24h English & Arabic times (with Arabic-Indic digit normalization `٠-٩` → `0-9`) while typing habit names, displaying a live reminder chip (`🔔 Daily 7:30 PM [×]`) and scheduling rock-solid native Android `AlarmManager` alarms via MethodChannel (`com.habittracker/alarms`).
  - **Configurable Dark Canvas Heatmap Home Screen Widget:** Android Home Screen widget rendering a dark rounded card (`#141416`, 24dp radius) with an interactive check-in button and a 16-week × 7-day completion heatmap grid drawn directly onto an Android `Canvas` Bitmap for zero layout lag. Includes per-widget habit selection via `WidgetConfigActivity`.
  - **Privacy & Security:** Local biometric unlock (`local_auth` / `FlutterFragmentActivity`), PBKDF2 PIN hashing, and AES-256-GCM encrypted JSON backup/restore (`cryptography` package).
  - **Optional Multi-Device Cloud Sync:** Firebase Auth (`CloudAuthService`) & Cloud Firestore (`CloudSyncService`) with Last-Write-Wins and session `deviceId` echo filtering. Safe fallback when unconfigured.
  - **Printable A4 PDF Export:** Multi-page printable A4 PDF export using `pdf` and `printing` packages (`PdfExportService`).

---

## 2. Working Method & Delivery Workflow

Our development loop follows these strict rules:

1. **Inspect Files First:** Always read and verify existing Dart, Kotlin, and Gradle files before modifying code. Zero guesswork or assumptions.
2. **Clean Cross-Platform Execution:** Make targeted edits in Dart (`lib/`), Kotlin (`android/app/src/main/kotlin/com/example/habittracker/`), and Android XML configurations (`android/app/src/main/res/`).
3. **Local Automated Verification:**
   - `flutter analyze --no-fatal-infos` (must be 0 warnings, 0 errors).
   - `flutter test` (all 29+ unit and widget tests must pass).
   - `flutter build apk --release` (must compile cleanly with ProGuard R8 minification).
4. **Version Control & CI/CD Delivery:** Stage, commit with clear descriptive commit messages, and run `git push origin main` to trigger automatic GitHub Actions build and GitHub Releases publishing.

---

## 3. Architecture & Database Layer

### State Management & Controllers
- **`HabitTrackerProvider` (`lib/controllers/habit_tracker_provider.dart`):** `ChangeNotifier` managing active month (`DateTime`), week 5 visibility, habit lists, notes, paper theme mode, mark style, week palette, locale, sound feedback, daily notification settings, onboarding state (`hasCompletedOnboarding`), first day of week (`firstDayOfWeek`), and habit goal duration (`habitGoalWeeks`).
- **Key Screens & Widgets:**
  - `HomeScreen` (`lib/screens/home_screen.dart`): Main responsive layout with 2-row header on narrow viewports (`< 500px`), compact 32x32 action buttons, and month picker.
  - `OnboardingScreen` (`lib/screens/onboarding_screen.dart`): 3-step animated setup PageView.
  - `WeekSection` & `DashedPillHeader` (`lib/widgets/week_section.dart`, `lib/widgets/dashed_pill_header.dart`): Clean week header with dynamic day ordering based on `firstDayOfWeek`.
  - `HabitRow` (`lib/widgets/habit_row.dart`): Inline editable text field with live `TimeParser` detection chip, 3-state `DayCircle` checkboxes, and drag handle.
  - `SettingsSheet` (`lib/widgets/settings_sheet.dart`): Stationery settings, "Personalize Setup" launcher, and live pending native alarms counter `[Scheduled: X]`.

### Native Android AlarmManager Engine
- **MethodChannel (`com.habittracker/alarms`):** Replaced `flutter_local_notifications` `zonedSchedule` with a native Kotlin `AlarmManager` + `BroadcastReceiver` pipeline.
- **Classes:**
  - `HabitAlarmScheduler.kt`: Uses `Calendar.getInstance()` (device local time) and `setAlarmClock()` / `setAndAllowWhileIdle()`. Persists alarms in `SharedPreferences` (`HabitAlarmPrefs`).
  - `HabitAlarmReceiver.kt`: `BroadcastReceiver` displaying high-priority notification (`"habit_alarms_v2"`) and automatically rescheduling the next day's alarm.
  - `HabitAlarmBootReceiver.kt`: Listens for `BOOT_COMPLETED` and `MY_PACKAGE_REPLACED` to reschedule all saved alarms.

### SQLite Database (`lib/data/database_helper.dart`)
- **Schema Version:** `v4` (`habittracker.db`).
- **Tables:**
  - `habits`: `id` (INTEGER PRIMARY KEY AUTOINCREMENT), `month_key` (TEXT), `week_number` (INTEGER), `habit_name` (TEXT), `sort_order` (INTEGER), `completions` (TEXT JSON array of `0`, `1`, `2`), `weekly_target` (INTEGER, default 7), `reminder_hour` (INTEGER), `reminder_minute` (INTEGER).
  - `settings`: `key` (TEXT PRIMARY KEY), `value` (TEXT).
- **Default Habits Initialization:** New months initialize with **3 default blank habit rows per week** (12 total for Weeks 1–4) with `updatedAt` set to epoch (`1970-01-01T00:00:00.000Z`) so populated remote cloud months win Last-Write-Wins. Guarded to prevent duplicate default row insertion.
- **Deletion & Undo Position Restoration:**
  - When deleting a habit, `HabitTrackerProvider` captures its `_lastDeletedHabit` and exact `_lastDeletedIndex`.
  - On `undoDelete()`, the habit is re-inserted at `originalIndex.clamp(0, habits.length)` and sequential `sortOrder` (`0, 1, 2, ...`) is re-normalized in SQLite across the week inside a transaction.

### SharedPreferences & Dart ↔ Kotlin Widget Bridge
- **Shared Storage File:** `FlutterSharedPreferences` (mode `Context.MODE_PRIVATE`).
- **Shared Key:** `flutter.widget_habits_json` stores serialized JSON list of habits (`id`, `title`, `streak`, `completedToday`, `colorHex`, `completionDates`).
- **Per-Widget Mapping:** `widget_habit_<appWidgetId>` maps each Android Home Screen widget instance to its specific habit ID.
- **Settings Persistence:** `HabitTrackerProvider` persists all settings (`theme_mode`, `week_palette`, `app_locale`, `mark_style`, `sound_enabled`, `notif_enabled`, `rem_hour`, `rem_min`, `has_completed_onboarding`, `first_day_of_week`, `habit_goal_weeks`, `app_lock_enabled`, `app_lock_pin_hash`) immediately to native `SharedPreferences`. `main.dart` awaits `loadSettings()` BEFORE `runApp(...)`.

---

## 4. GitHub CI/CD & App Distribution Pipeline

- **Workflow File:** `.github/workflows/release-apk.yml`.
- **Triggers:** Push to `main` branch or manual `workflow_dispatch`.
- **Environment & Build Steps:**
  - Runner: `ubuntu-latest`.
  - Java: Java 17 (`temurin` via `actions/setup-java@v5`).
  - Flutter: `stable` channel (cached via `subosito/flutter-action@v2`).
  - Android Gradle Plugin: `9.1.1` (`android/settings.gradle.kts`).
  - Verification: `flutter pub get`, `flutter analyze --no-fatal-infos`, `flutter test`.
  - Build: `flutter build apk --release`.
  - Release Publishing: `softprops/action-gh-release@v2` publishes `build/app/outputs/flutter-apk/app-release.apk` tagged `v1.0.${{ github.run_number }}` with `make_latest: true` and generated release notes.
- **Distribution Ecosystem:**
  - Public repository: `https://github.com/pro-haitham/habit-tracker`.
  - GitHub Release download link: `https://github.com/pro-haitham/habit-tracker/releases/latest/download/app-release.apk`.
  - Cloudflare Workers hub serves app metadata (`my-apps` → `apps/habit-tracker`) pointing `downloadUrl` directly to the GitHub Release asset.

---

## 5. Problems Faced, Root Causes & Permanent Fixes (Do Not Regress)

1. **Flutter 3.47+ Deprecation `info` Breaking CI:**
   - *Fix:* Always run `flutter analyze --no-fatal-infos` so non-fatal deprecation `info` notices do not fail CI while real warnings and errors still do.
2. **Flutter 3.50+ AGP Requirement:**
   - *Fix:* Maintain `id("com.android.application") version "9.1.1"` in `android/settings.gradle.kts`.
3. **Release APK Alarms Failing (ZonedSchedule Stripping & Timezone Bugs):**
   - *Root Cause:* Flutter plugin `zonedSchedule` relies on timezone database lookups and reflection that can fail silently in release builds.
   - *Fix:* Migrated per-habit alarms to a native Android Kotlin `AlarmManager` (`HabitAlarmScheduler.kt` + `HabitAlarmReceiver.kt`) using `Calendar.getInstance()` (device local time).
   - Maintain explicit keep rules in `android/app/proguard-rules.pro`:
     ```proguard
     -keep class com.dexterous.** { *; }
     -keepattributes Signature
     -keepattributes *Annotation*
     -keep class com.google.gson.** { *; }
     ```
   - Declare `HabitAlarmReceiver` and `HabitAlarmBootReceiver` in `AndroidManifest.xml`.
   - Decouple per-habit scheduled reminders from the global settings toggle and reschedule habit alarms on app startup.
4. **Undo Moving Deleted Habit to the End:**
   - *Root Cause:* Restored habit was appended to the list and assigned next `sortOrder`.
   - *Fix:* Store `_lastDeletedIndex` before deletion and re-insert habit at `originalIndex.clamp(0, habits.length)` with transaction-based sort order re-normalization.
5. **Widget Duplicates, Empty State, and Resize Crashes:**
   - *Fix:* Maintain only ONE widget `<receiver>` (`.HabitTrackerWidgetProvider`) in `AndroidManifest.xml`.
   - Align storage key `flutter.widget_habits_json` across Dart and Kotlin.
   - Clamp Canvas `Bitmap` dimensions (max `600x260` px) inside `try/catch` block.
   - Attach explicit `PendingIntent.getActivity(...)` to `WidgetConfigActivity.kt`.
6. **Multiple App Instances in Android Recents:**
   - *Fix:* Keep `android:launchMode="singleTask"` on `.MainActivity` and `android:taskAffinity=""` + `android:excludeFromRecents="true"` on `.WidgetConfigActivity` in `AndroidManifest.xml`.
7. **Week Header Clutter:**
   - *Fix:* Do NOT re-add `RubberStampWidget` or any `100%` badge to `DashedPillHeader`. Keep `Week X` title and day column headers (`Mon Tue Wed...`) completely clean and unobstructed.

---

## 6. Coding, UI & Security Patterns

- **Security & Intent Safety:**
  - All Android `PendingIntent` instances specify `FLAG_IMMUTABLE` and explicit target components.
  - `MainActivity` extends `FlutterFragmentActivity` for biometric auth compatibility (`local_auth`).
  - No secret keys, credentials, or private keystores committed to repository. Release APK uses standard debug signing key configured in `android/app/build.gradle.kts`.
- **Strict Input Validation in `TimeParser`:**
  - Normalizes Arabic-Indic digits (`٠-٩` → `0-9`).
  - Requires explicit colon (`HH:MM`) or meridian marker (`am`/`pm`/`ص`/`م`/`مساءً`/`صباحاً`) so plain text or numbers (`"Read 20 pages"`, `"Push-ups 50"`) are never misparsed.
  - Deterministic 32-bit notification IDs derived via `habit.id.hashCode & 0x7FFFFFFF`.
- **UI/UX Conventions:**
  - High-contrast text and border styling across all 4 stationery paper themes.
  - Haptic feedback (`HapticFeedback.selectionClick()`, `HapticFeedback.mediumImpact()`) on interactive controls.
  - Smooth animation curves (`Curves.easeOutBack`, `AnimatedContainer` 350ms duration).
  - Compact `32x32` icon buttons (`visualDensity: VisualDensity.compact`) on top header to prevent `RenderFlex` overflows on narrow screens (`360px`).
