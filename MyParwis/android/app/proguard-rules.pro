# R8 rules for MyParwis release builds.
#
# Flutter's embedding is reachable from the manifest (activities, services,
# application) and the generated plugin registrant, so R8 keeps what is used
# without a broad `io.flutter.**` keep. Keeping every embedding class would
# prevent inlining and defeat part of the shrinking.

# FVP registers an Android plugin even though the app only uses it on Linux.
# Keep the class (including its JNI method names) so registration never fails.
-keep class com.mediadevkit.fvp.** { *; }

# JNI entry points must keep their names across every library.
-keepclasseswithmembernames class * {
    native <methods>;
}

# Metadata used by Play Services / Tink / AndroidX reflection.
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Flutter's deferred-component manager references Play Core, but this app does
# not install deferred features. R8 can safely ignore the optional classes.
-dontwarn com.google.android.play.core.**
