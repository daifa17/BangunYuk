# Flutter Wrapper
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.gdelataillade.alarm.** { *; }

# Prevent Proguard from stripping SharedPreferences models
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

-dontwarn **
