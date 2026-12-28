# Flutter Keep Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }

# Ignore Play Store Deferred Components optional classes
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# Sqflite Keep Rules
-keep class com.tekartik.sqflite.** { *; }

# Flutter Local Notifications & Gson Keep Rules
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }

# Home Widget Keep Rules
-keep class es.antonborri.home_widget.** { *; }

# Local Auth Biometric Keep Rules
-keep class io.flutter.plugins.localauth.** { *; }

# Firebase & Firestore Keep Rules
-keep class com.google.firebase.** { *; }
-keep class com.google.firestore.** { *; }
