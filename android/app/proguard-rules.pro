# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Telephony Plugin
-keep class com.shounakmulay.telephony.** { *; }
-keep interface com.shounakmulay.telephony.** { *; }

# Connectivity Plus
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# Shared Preferences
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# Permission Handler
-keep class com.baseflow.permissionhandler.** { *; }

# Hive / path_provider
-keep class io.flutter.plugins.pathprovider.** { *; }

# Firebase Cloud Firestore and Core
-keep class io.flutter.plugins.firebase.** { *; }
-keep class com.google.firebase.** { *; }

-dontwarn com.shounakmulay.telephony.**
