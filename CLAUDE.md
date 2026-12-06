# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Flutter app that reads device/hardware/battery/storage/system info through generated native interop: **JNIgen on Android** (Dart → JNI → Kotlin facade) and **FFIgen on iOS** (Dart → `@Native` bindings → C ABI → Swift `@_cdecl`). README.md is the detailed design doc (call-flow diagrams, platform limitations, benchmark results).

## Hard rules

- **No MethodChannel/EventChannel for device data.** The only channel (`ndx/benchmark_baseline` in `MainActivity.kt` / `AppDelegate.swift`, `lib/src/features/benchmark/method_channel_baseline.dart`) exists as the benchmark's comparison baseline and must stay labelled that way.
- **Never fabricate platform support.** A value the OS doesn't expose is `null`/"Not exposed" in the UI, never a guess. Placeholder values from emulators are filtered (e.g. CPU max frequency < 100 MHz → unknown in `android_device_info_repository.dart`).
- Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart` (deprecated since Flutter 3.47).
- Generated bindings (`lib/src/native/*/generated/*.g.dart`) are committed and never hand-edited; regenerate instead.

## Toolchain

Flutter **3.50.2** pinned with fvm (`.fvm/fvm_config.json`). Prefix commands with `fvm`, or put the pinned SDK first on PATH (`.fvm/flutter_sdk/bin`, or `~/fvm/versions/3.50.2/bin`). Android builds need JDK 21; Android Studio's JBR works: `JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"`.

## Commands

```bash
fvm flutter pub get
fvm dart analyze                       # lint (flutter_lints; android/ ios/ build/ excluded)
fvm flutter test                       # all host tests (fake native APIs, no device)
fvm flutter test test/native/android_repository_test.dart          # one file
fvm flutter test test/widget/app_test.dart --plain-name "wide layout"  # one test by name
fvm flutter test integration_test/native_interop_test.dart -d <device> # real JNIgen/FFIgen calls
fvm flutter drive --profile --driver=test_driver/integration_test.dart \
  --target=integration_test/benchmark_test.dart -d <device>            # headless benchmark
```

Regenerating bindings (only after changing a native interface):

```bash
fvm flutter build apk --debug   # JNIgen binds COMPILED Kotlin classes (build/app/tmp/kotlin-classes/debug), so build first
PATH="$PWD/.fvm/flutter_sdk/bin:$PATH" dart run tool/jnigen.dart   # jnigen shells out to `flutter`; pinned SDK must be first
fvm dart run tool/ffigen.dart   # parses native/ios/include/ndx_bridge.h
```

## Architecture

Layering: `lib/src/domain` (pure models + `DeviceInfoRepository` interface) ← `lib/src/native` (platform implementations) ← `lib/src/app` (Riverpod providers, shell) → `lib/src/features/<section>` (pages/controllers) using `lib/src/shared/widgets`.

- **Repository selection**: `native/repository_factory.dart` picks `AndroidDeviceInfoRepository`, `IOSDeviceInfoRepository`, or `UnsupportedDeviceInfoRepository`; it is exposed via `app/providers.dart`. Tests override that provider with fakes from `test/support/fakes.dart`.
- **Two-layer native split per platform**: `*_native_api.dart` is a thin interface over the generated bindings (the only code touching JNI/FFI types); `*_device_info_repository.dart` converts raw values (constants, units, `-1` sentinels) into domain models and classifies errors. Repository tests substitute a fake native API, so conversion logic is tested without a device.
- **Every call returns `NativeCallResult<T>`** (value or `NativeError`, plus timing and API description). `native/native_call.dart` (`traceNativeCall`/`traceNativeCallAsync`) does the timing; the UI shows it on every card.
- **Interop Inspector** operations are declared by the repository as `NativeOperation`s with an `ExpectedOutcome` (some are deliberately expected failures, e.g. Android `Build.getSerial()` → `SecurityException`, iOS NULL pointer / background-isolate calls). `integration_test/native_interop_test.dart` asserts each operation behaves as declared. `BenchmarkProbes` supplies the ping/battery calls the benchmark compares against the MethodChannel baseline.
- **Navigation**: the `Section` enum in `app/sections.dart` drives the drawer (phone) / navigation rail (wide) in `app/app.dart`.

### Android native side
`android/app/src/main/kotlin/.../bridge/` holds a Kotlin facade (`DeviceInfoBridge.kt`) returning typed snapshot classes (`Snapshots.kt`); jnigen binds that package plus `android.os.Build` directly. R8 keep rules for the bound classes are in `android/app/proguard-rules.pro`; adding bound classes requires keeping them, or release builds break. jnigen quirks: Java exceptions arrive as `JThrowable`; static getters become properties (`getSerial()` → `Build.serial`); release JNI references eagerly (`toDartString(releaseOriginal: true)`).

### iOS native side
`native/ios/include/ndx_bridge.h` is the single C ABI contract; Swift (`native/ios/Sources/*.swift`) implements it with `@_cdecl` and imports the same header so structs match. Caller (Dart) owns all memory: fixed-size char buffers, nothing malloc'd across the boundary, status codes + `ndx_copy_last_error()`. **`hook/build.dart`** (native-assets build hook) compiles the Swift with `xcrun swiftc` into a dylib registered as a `CodeAsset`; its asset name must match `assetId` in `tool/ffigen.dart`. ffigen config requires an explicit include filter for `ndx_`/`Ndx`/`NDX_` declarations or output is empty.

Threading: UIKit is main-thread only, and the Swift bridge returns `NDX_ERROR_NOT_MAIN_THREAD` when called from a background isolate. Only the root isolate (which runs on the iOS main thread) may call UIKit-backed functions. JNI calls on Android work from any isolate.
