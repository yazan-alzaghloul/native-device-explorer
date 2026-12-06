# Native Device Explorer

A Flutter 3.50 app that reads device, hardware, battery, storage, and system information through **direct, synchronous, type-safe native interop**:

| Platform | Generator | Path from Dart to the OS |
|---|---|---|
| Android | **JNIgen 1.1.1** (+ `package:jni` 1.2.1, `jni_flutter` 1.1.0) | Dart → generated bindings → JNI (C) → Kotlin facade → Android APIs |
| iOS | **FFIgen 23.0.0** (+ `package:ffi`, build hooks) | Dart → generated `@Native` bindings → C ABI → Swift `@_cdecl` → UIKit / Foundation |

No device data goes through `MethodChannel`/`EventChannel`. A MethodChannel exists **only** as the baseline in the experimental benchmark, and it is labelled that way in code and UI.

**New to JNIgen or FFIgen?** [Read the step-by-step build guide](https://yazan-alzaghloul.github.io/native-device-explorer/build-guide.html). It rebuilds this app from an empty folder, with diagrams and copyable code. Its source is [docs/build-guide.html](docs/build-guide.html).

## Screenshots

Captured on an Android 13 emulator (Pixel 6) and the iOS 26.1 simulator (iPhone 17 Pro).

**Android (JNIgen)**

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/android-overview.png" width="220" alt="Android overview"></td>
    <td align="center"><img src="docs/screenshots/android-inspector.png" width="220" alt="Android interop inspector"></td>
    <td align="center"><img src="docs/screenshots/android-benchmark.png" width="220" alt="Android benchmark"></td>
    <td align="center"><img src="docs/screenshots/android-hardware-dark.png" width="220" alt="Android hardware, dark mode"></td>
  </tr>
  <tr>
    <td align="center"><sub>Overview: every card shows its native call time</sub></td>
    <td align="center"><sub>Inspector: <code>Build.getSerial()</code> surfaces a typed <code>SecurityException</code> with its Java stack trace</sub></td>
    <td align="center"><sub>Benchmark: JNIgen vs. the MethodChannel baseline</sub></td>
    <td align="center"><sub>Hardware in dark mode; unavailable values are labelled, never invented</sub></td>
  </tr>
</table>

**iOS (FFIgen)**

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/ios-overview.png" width="220" alt="iOS overview"></td>
    <td align="center"><img src="docs/screenshots/ios-battery.png" width="220" alt="iOS battery"></td>
    <td align="center"><img src="docs/screenshots/ios-inspector.png" width="220" alt="iOS interop inspector"></td>
  </tr>
  <tr>
    <td align="center"><sub>Overview through the Swift <code>@_cdecl</code> bridge</sub></td>
    <td align="center"><sub>Battery: fields iOS has no public API for are marked "Not exposed"</sub></td>
    <td align="center"><sub>Inspector: a UIKit call from a background isolate is refused with <code>NDX_ERROR_NOT_MAIN_THREAD</code> instead of crashing</sub></td>
  </tr>
</table>

---

## Contents

1. [Requirements](#requirements)
2. [Build and run](#build-and-run)
3. [Architecture](#architecture)
4. [Call flows](#call-flows)
5. [Android: JNIgen](#android-jnigen)
6. [iOS: FFIgen](#ios-ffigen)
7. [Sync vs. async, threads, permissions](#sync-vs-async-threads-permissions)
8. [Known platform limitations](#known-platform-limitations)
9. [Testing](#testing)
10. [Benchmark methodology and results](#benchmark-methodology-and-results)

---

## Requirements

Verified with this toolchain:

| Tool | Version |
|---|---|
| Flutter | **3.50.2** stable (pinned via fvm: `.fvm/fvm_config.json`) |
| Dart | 3.14.2 |
| Xcode | 27.2 (iOS deployment target 15.0) |
| Android | AGP 9.3.1, Kotlin 2.4.20 (AGP built-in Kotlin), compileSdk 36, JDK 21 (Android Studio JBR) |
| LLVM / libclang | Xcode's (used by FFIgen) |

Flutter 3.50 note: Material moved to `package:material_ui`. `package:flutter/material.dart` has been deprecated since 3.47, and this project imports `material_ui` throughout.

## Build and run

```bash
fvm install 3.50.2
```

```bash
fvm flutter pub get
```

```bash
fvm flutter run            # pick an Android device/emulator or an iOS simulator/device
```

The generated bindings are committed, so a plain `flutter run` works. You only need to regenerate after changing native interfaces (see below).

---

## Architecture

```mermaid
flowchart TB
  subgraph P["1 · Presentation (lib/src/features, lib/src/shared)"]
    UI[Overview · Hardware · Battery · Storage · System · Inspector · Benchmark]
  end
  subgraph S["2 · Application / state (lib/src/app, *_controller.dart)"]
    RP[Riverpod providers<br/>sync section providers · InspectorController · BenchmarkController]
  end
  subgraph D["3 · Domain (lib/src/domain)"]
    REPO[[DeviceInfoRepository]]
    M[DeviceInfo · HardwareInfo · BatteryInfo · StorageInfo · SystemInfo · NativeCallResult]
  end
  subgraph N["4 · Native interop (lib/src/native)"]
    AR[AndroidDeviceInfoRepository] --> AAPI[AndroidNativeApi<br/>JniAndroidNativeApi]
    IR[IOSDeviceInfoRepository] --> IAPI[IosNativeApi<br/>FfiIosNativeApi]
    AAPI --> AG[(generated/android_bindings.g.dart<br/>JNIgen)]
    IAPI --> IG[(generated/ios_bindings.g.dart<br/>FFIgen)]
  end
  subgraph X["5 · Platform implementations"]
    K[android/app/src/main/kotlin/.../bridge<br/>DeviceInfoBridge.kt · Snapshots.kt]
    SW[native/ios<br/>include/ndx_bridge.h · Sources/DeviceInfoBridge.swift]
  end
  UI --> RP --> REPO
  REPO -.implemented by.-> AR & IR
  AG --> K
  IG --> SW
```

Design rules:

- **The UI never branches on platform.** It depends only on `DeviceInfoRepository`. `createPlatformRepository()` in `lib/src/native/repository_factory.dart` is the only `Platform.isX` check.
- **Two seams per platform.** `*NativeApi` is the only code that touches generated bindings, and it returns plain Dart records (raw snapshots). The `*DeviceInfoRepository` converts those records to domain models (platform constants → enums, deci-°C → °C, `-1` sentinels → `null`). That conversion is unit-tested with fakes.
- **Every call returns a `NativeCallResult<T>`** carrying API name, platform, technology, parameters, raw native response, Dart-measured duration (ns), status (`success` / `failure` / `unsupported`), and a typed `NativeError`. Native exceptions never escape into widgets.
- **Generated code is isolated** in `lib/src/native/*/generated/` and never edited by hand.
- **Unsupported is explicit.** Nullable model fields mean "this platform does not expose it", and the UI renders them with a reason ("Not exposed by iOS public APIs"). Desktop and web hosts get `UnsupportedDeviceInfoRepository`, never a hidden fallback.

### Project layout

```
lib/src/
  app/            app.dart (adaptive shell) · providers.dart · theme.dart · sections.dart
  core/           format.dart
  domain/         device_info_repository.dart · models/
  native/         native_call.dart (timing + error classification) · repository_factory.dart
    android/      android_native_api.dart · android_device_info_repository.dart · generated/
    ios/          ios_native_api.dart · ios_device_info_repository.dart · generated/
  features/       overview · hardware · battery · storage · system · inspector · benchmark
  shared/widgets/ info_card · native_result_view · section_page
android/app/src/main/kotlin/dev/ndx/native_device_explorer/bridge/   Kotlin facade
native/ios/include/ndx_bridge.h · native/ios/Sources/*.swift            iOS C ABI + Swift
hook/build.dart        build hook: compiles the Swift bridge for iOS
tool/jnigen.dart       JNIgen generator script
tool/ffigen.dart       FFIgen generator script
```

---

## Call flows

### Android: `batteryInfo()`

```mermaid
sequenceDiagram
  participant W as BatteryPage
  participant R as AndroidDeviceInfoRepository
  participant A as JniAndroidNativeApi
  participant G as JNIgen bindings
  participant J as JNI (libjni + C)
  participant K as DeviceInfoBridge.kt
  participant OS as BatteryManager / sticky intent
  W->>R: ref.watch(batteryInfoProvider)
  R->>R: start Stopwatch
  R->>A: battery()
  A->>G: DeviceInfoBridge.battery(context)
  G->>J: CallStaticObjectMethod (same thread, synchronous)
  J->>K: battery(Context)
  K->>OS: getIntProperty / registerReceiver(null, ACTION_BATTERY_CHANGED)
  K-->>G: BatterySnapshot (global ref)
  A->>G: s.levelPercent, s.health, s.technology … (typed getters)
  A->>A: release() refs → Dart record
  R->>R: stop Stopwatch · map constants → BatteryInfo
  R-->>W: NativeCallResult#lt;BatteryInfo#gt;
```

### iOS: `batteryInfo()`

```mermaid
sequenceDiagram
  participant W as BatteryPage
  participant R as IOSDeviceInfoRepository
  participant A as FfiIosNativeApi
  participant G as FFIgen @Native
  participant S as Swift @_cdecl
  participant OS as UIDevice / ProcessInfo
  W->>R: ref.watch(batteryInfoProvider)
  R->>A: battery()
  A->>A: arena#lt;NdxBatteryInfo#gt;() (Dart-owned memory)
  A->>G: ndx_get_battery_info(ptr)
  G->>S: direct C call (symbol from ndx_ios_bridge.framework)
  S->>S: Thread.isMainThread? else NDX_ERROR_NOT_MAIN_THREAD
  S->>OS: isBatteryMonitoringEnabled = true, read batteryLevel, batteryState
  S-->>A: NDX_OK + filled struct
  A->>A: copy to Dart record · arena freed
  R-->>W: NativeCallResult#lt;BatteryInfo#gt;
```

On a non-OK status, `FfiIosNativeApi` calls `ndx_copy_last_error()` and throws `IosBridgeException`, which the repository turns into a `NativeError` with a stable code (`null_argument`, `not_main_thread`, `internal`).

---

## Android: JNIgen

### What JNIgen does and does not do (verified against 1.1.1)

- It **reads compiled `.class`/`.jar` files or Java sources**, not Kotlin sources. Kotlin is supported by binding the compiled classes; JNIgen reads Kotlin metadata to get nullability (Kotlin `String?` → `JString?`, `Long?` → `JLong?`) and to turn `suspend fun` into `async`. So the Kotlin must be **compiled before** generating.
- Config is a **Dart script** (`JniGenerator`). The YAML format is deprecated.
- Calls are plain FFI calls: synchronous, on the calling thread. Java exceptions are rethrown in Dart as `JThrowable` (with `message` and `javaStackTrace`).
- Java objects returned to Dart hold **JNI global references**. They are freed by a `NativeFinalizer`, but this project releases them eagerly (`toDartString(releaseOriginal: true)`, `release()`), which matters at 10,000 calls.
- The Android `Context` comes from `package:jni_flutter` (`androidApplicationContext`), not from `package:jni`.
- Static Java getters become Dart getters: `Build.getSerial()` is exposed as `Build.serial`.

### Native implementation

`DeviceInfoBridge` is a Kotlin `object` whose methods are all `@JvmStatic`. Each returns an immutable snapshot class (`DeviceSnapshot`, `HardwareSnapshot`, …) built from:

| Module | Android APIs |
|---|---|
| Device | `Build.*`, `Build.VERSION.*`, `Settings.Global.DEVICE_NAME` |
| Hardware | `Runtime.availableProcessors`, `Build.SOC_*` (31+), `/proc/cpuinfo`, `cpuinfo_max_freq`, `ActivityManager.MemoryInfo`, `DisplayManager` + `Display.Mode`, `DisplayMetrics` |
| Battery | `BatteryManager.getIntProperty`, `isCharging`, sticky `ACTION_BATTERY_CHANGED` (health, plug type, technology, temperature, voltage, cycle count on 34+) |
| Storage | `StatFs(filesDir)`, `StorageStatsManager.getTotalBytes/getFreeBytes(UUID_DEFAULT)` |
| System | `System.getProperty("os.version" / "os.arch" / "java.vm.version")`, `Locale`, `TimeZone`, `PackageManager.getPackageInfo`, `SystemClock` |

In addition, `android.os.Build` is bound **directly from `android.jar`** (no Kotlin), to show that mode in the Inspector: `Build.MODEL`, `Build$VERSION.SDK_INT`, and the restricted `Build.getSerial()`.

`android/app/proguard-rules.pro` keeps the bridge package: JNI looks classes up by name at runtime, which R8 can't see.

### Regenerating

```bash
fvm flutter build apk --debug       # compiles Kotlin → build/app/tmp/kotlin-classes/debug
```

```bash
export PATH="$PWD/.fvm/flutter_sdk/bin:$PATH"   # pinned 3.50.2 first, see note below
dart run tool/jnigen.dart
```

Put the pinned SDK first on `PATH` as shown: JNIgen shells out to `flutter`, and an older global Flutter fails version resolution (it recovers, but slower). The first run builds JNIgen's `ApiSummarizer.jar` and runs a Gradle stub to collect `android.jar` and the AndroidX classpath (`AndroidSdk(addGradleDeps: true)`).

---

## iOS: FFIgen

### Pipeline

```mermaid
flowchart LR
  H[native/ios/include/ndx_bridge.h<br/>C structs + functions] -->|tool/ffigen.dart| B[ios_bindings.g.dart<br/>@Native + @DefaultAsset]
  H -->|-import-objc-header| SW[Sources/DeviceInfoBridge.swift<br/>@_cdecl exports]
  SW -->|hook/build.dart → xcrun swiftc -emit-library| DY[libndx_ios_bridge.dylib<br/>CodeAsset]
  DY -->|Flutter native assets| FW[Runner.app/Frameworks/<br/>ndx_ios_bridge.framework]
  B -. resolves symbols in .-> FW
```

- **The header is the contract.** FFIgen parses it, and Swift imports the very same header with `-import-objc-header`, so the struct layouts are identical on both sides by construction.
- **Swift is compiled by the build hook with `swiftc` directly.** `package:native_toolchain_c` compiles C, C++, and Objective-C, but not Swift. The hook picks the SDK (`iphoneos` / `iphonesimulator`), architecture, and deployment target from the build config. Flutter then wraps the dylib in a framework, fixes its install name, and embeds and signs it.
- **Bindings use `@Native` with an asset id**, so there is no `DynamicLibrary.open` and no symbol lookup by string in hand-written code.
- **Memory:** the caller owns everything. Dart allocates structs in an `Arena`, Swift fills them, and strings are fixed-size NUL-terminated UTF-8 buffers truncated on a character boundary. Nothing is malloc'd across the boundary, so nothing needs freeing. `Array<Char>.elements` (Dart 3.8+) decodes them.
- **FFIgen 23 note:** top-level declarations are *excluded by default*. `tool/ffigen.dart` opts in with a `Visitor` (`ndx_*` functions, `Ndx*` structs, `NDX_*` constants).

| Module | Apple APIs |
|---|---|
| Device | `UIDevice` (model, name, systemName/Version, idiom), `uname().machine`, `SIMULATOR_MODEL_IDENTIFIER`, `targetEnvironment(simulator)` |
| Hardware | `ProcessInfo` (processor counts, physicalMemory, thermalState), `sysctlbyname` (`machdep.cpu.brand_string`, `hw.perflevel*`), `os_proc_available_memory()`, `UIWindowScene.screen` (bounds, scale, nativeBounds, maximumFramesPerSecond) |
| Battery | `UIDevice.batteryLevel/batteryState` (monitoring enabled on demand), `ProcessInfo.isLowPowerModeEnabled` |
| Storage | `URLResourceValues` volume capacities (total, available, important, opportunistic), `FileManager.attributesOfFileSystem` |
| System | `ProcessInfo.operatingSystemVersion(String)`, `uname()` (Darwin release/version), `Locale`, `TimeZone`, `Bundle.main` |

### Regenerating

```bash
fvm dart run tool/ffigen.dart
```

The Swift side needs no generation step: the build hook recompiles it whenever the header or a `.swift` file changes.

---

## Sync vs. async, threads, permissions

| Operation | Execution | Notes |
|---|---|---|
| All 5 module reads, both platforms | **Synchronous** | Exposed as plain sync Riverpod `Provider`s; refresh is `ref.invalidate`. No `Future` wrappers. |
| Android calls from a background isolate | Async (by choice) | Works: JNI attaches any thread. The Inspector demonstrates it. |
| iOS UIKit reads (device, hardware, battery) | Main thread only | Dart's root isolate runs on the iOS main thread (merged UI/platform threads), so normal calls succeed. From a background isolate, Swift returns `NDX_ERROR_NOT_MAIN_THREAD` instead of crashing. Demonstrated in the Inspector. |
| iOS storage/system (Foundation) | Any thread | Demonstrated from a background isolate. |
| Battery *changes* | Polling (5 s) | Push updates would need native → Dart callbacks (BroadcastReceiver / `UIDevice.batteryStateDidChangeNotification`). The reads are ~µs, so polling is simpler. |
| `StorageStatsManager.getTotalBytes` | Sync, may do disk I/O | Needs no permission (unlike `queryStatsForUid`). |
| `Build.getSerial()` | Throws | Needs `READ_PRIVILEGED_PHONE_STATE` (system apps only) on API 29+. Kept as an "expected failure" in the Inspector. |

Loading states: section reads complete within one frame, so they have no spinner (a fake one would be misleading). Real loading and progress states exist where work is actually asynchronous: the benchmark runner, and background-isolate Inspector calls.

## Known platform limitations

- **iOS battery:** only level, charging state, and Low Power Mode are public. Health, temperature, voltage, technology, cycle count, and charging source are **not exposed**, and the app shows them as such. On the **simulator** the level is always unknown (`-1`).
- **iOS device name:** since iOS 16 `UIDevice.name` returns a generic name ("iPhone") unless the app holds the `com.apple.developer.device-information.user-assigned-device-name` entitlement.
- **iOS model:** `uname().machine` gives the identifier (`iPhone17,1`). There is no public API for the marketing name, and the app does not ship a lookup table.
- **iOS memory:** no device-wide free-RAM API. The app shows `os_proc_available_memory()` (this app's headroom), labelled as such. On the simulator, physical memory and CPU counts are the **host Mac's**.
- **iOS display:** no DPI API, and only the maximum refresh rate.
- **iOS CPU brand:** `machdep.cpu.brand_string` exists on the simulator (host CPU) but not on devices.
- **Android emulator detection** is a heuristic over `Build` fields. Android has no public API for it.
- **Android CPU frequency** / `/proc/cpuinfo` may be unreadable on some devices (SELinux). The app shows "Not exposed".
- **Storage:** "app-accessible" (what this app can write) and "filesystem/device" (whole storage, including OS-reserved space) are deliberately separate figures. Android's `StorageStatsManager` total is the marketed capacity.
- **Kernel version:** Android `os.version`; iOS gives the Darwin release via `uname()`.

---

## Testing

```bash
fvm flutter test                                   # 63 host tests: models, repositories, conversion, errors, timing, widgets
```

```bash
fvm flutter test integration_test/native_interop_test.dart -d <device>   # real JNIgen / FFIgen calls
```

| Area | Where |
|---|---|
| Model JSON serialization and parsing, nulls, unknown enums, malformed input | `test/domain/models_test.dart` |
| Repository behaviour, native data conversion (constants, units, sentinels), error classification, repeated calls, timing | `test/native/android_repository_test.dart`, `test/native/ios_repository_test.dart` (fake native APIs) |
| Benchmark statistics, runner, overhead separation | `test/features/benchmark_test.dart` |
| UI: navigation, unsupported markers, error + retry, inspector, wide layout, zero-size viewport | `test/widget/app_test.dart` |
| Real native layer on device: all modules, all Inspector operations behave as declared, 10,000 repeated calls | `integration_test/native_interop_test.dart` |

The integration test passes on the **iOS 26.1 simulator** and the **Android 13 (API 33) emulator**.

---

## Benchmark methodology and results

The Benchmark screen (and its headless twin `integration_test/benchmark_test.dart`) compares **equivalent operations**:

- **`ping(value)`** returns `value + 1`. It does no platform work, so it measures the boundary alone.
- **`batteryLevel()`** reads the battery level through the platform API (`BatteryManager.getIntProperty(CAPACITY)` / `UIDevice.batteryLevel`).

Each runs **100, 1,000, and 10,000** times through the direct binding (JNIgen/FFIgen) and through a MethodChannel whose handlers (`MainActivity.kt`, `AppDelegate.swift`) do the same work.

Separating measurement and native time from interop cost:

1. **Per-call samples.** Each sample is the `Stopwatch` delta around exactly one call, after 50 warm-up calls. The runner yields to the event loop between 250-call chunks, outside the measured intervals.
2. **Harness overhead.** The median time of an empty Dart call measured the same way is subtracted, giving the *adjusted median*.
3. **Native self-timing.** For direct battery reads, the native side also times its own work (`System.nanoTime` / `DispatchTime`) and returns it. *Boundary overhead* = adjusted median − native median.
4. **Reported per run:** average, median, minimum, maximum, p95, total, harness overhead, adjusted median, and (where available) native median and boundary overhead.

Run with representative (AOT) code:

```bash
fvm flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/benchmark_test.dart -d <device>
```

### Results (10,000 calls)

**Android 13 emulator (arm64), profile mode:**

| Operation | Mechanism | Median | Average | Native work | Boundary overhead |
|---|---|---|---|---|---|
| ping | **JNIgen** | **209 ns** | 369 ns | — | — |
| ping | MethodChannel | 60.5 µs | 85.1 µs | — | — |
| batteryLevel | **JNIgen** | 224.5 µs | 249.8 µs | 222.2 µs | **≈2.2 µs** |
| batteryLevel | MethodChannel | 296.6 µs | 336.7 µs | — | — |

**iOS 26.1 simulator, debug mode** (the simulator supports debug builds only):

| Operation | Mechanism | Median | Average | Native work |
|---|---|---|---|---|
| ping | **FFIgen** | ≤42 ns* | **39 ns** | — |
| ping | MethodChannel | 36.7 µs | 40.4 µs | — |
| batteryLevel | **FFIgen** | 250 ns | 280 ns | 208 ns |
| batteryLevel | MethodChannel | 34.0 µs | 35.3 µs | — |

\* On iOS, Dart's `Stopwatch` ticks at 24 MHz (≈41.7 ns per tick), so a single FFI call is *below timer resolution*. Use the 10,000-call average/total. The app shows the timer frequency for this reason.

Takeaways:

- A direct call costs **hundreds of nanoseconds or less**; a MethodChannel round trip costs **tens of microseconds**. That is two to three orders of magnitude for the crossing itself.
- When the platform API is itself expensive (Android `BatteryManager` is a Binder IPC of ~220 µs), the interop mechanism matters much less. Self-timing makes this visible: JNIgen added ~2 µs to a ~222 µs call.
- Emulator and simulator numbers are indicative only. Measure on physical devices in profile/release mode before drawing conclusions.
