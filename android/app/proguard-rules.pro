# JNI looks classes and members up by name at runtime, which R8 cannot see.
# Keep the whole bridge package (snapshot getters included) in release builds.
-keep class dev.ndx.native_device_explorer.bridge.** { *; }
