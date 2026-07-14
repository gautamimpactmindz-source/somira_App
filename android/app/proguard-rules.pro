# Keep Flutter and plugin classes discoverable via reflection.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# Firebase Cloud Messaging (release minification)
-keep class com.google.firebase.messaging.** { *; }
-keep class com.google.firebase.iid.** { *; }
-dontwarn com.google.firebase.messaging.**

# Native alarm bridge (FCM → AlarmManager → foreground service)
-keep class com.app.somira.** { *; }
