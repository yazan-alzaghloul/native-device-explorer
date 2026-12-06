import 'dart:isolate';

import 'package:jni/jni.dart';

import '../../domain/device_info_repository.dart';
import '../../domain/models/battery_info.dart';
import '../../domain/models/device_info.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/hardware_info.dart';
import '../../domain/models/native_call_result.dart';
import '../../domain/models/storage_info.dart';
import '../../domain/models/system_info.dart';
import '../native_call.dart';
import 'android_native_api.dart';

/// [DeviceInfoRepository] backed by JNIgen. Owns the conversion from raw
/// Android values (BatteryManager constants, deci-degrees, kHz…) to the
/// platform-neutral domain models.
class AndroidDeviceInfoRepository implements DeviceInfoRepository {
  AndroidDeviceInfoRepository({
    required this._api,
    this._isolateApiFactory = JniAndroidNativeApi.new,
  });

  final AndroidNativeApi _api;

  /// Creates an API instance inside a background isolate. Must be sendable
  /// (a top-level or static function / constructor tear-off).
  final AndroidNativeApi Function() _isolateApiFactory;

  static const _bridge = 'dev.ndx.native_device_explorer.bridge.DeviceInfoBridge';

  @override
  NativePlatform get platform => NativePlatform.android;

  @override
  InteropTechnology get technology => InteropTechnology.jnigen;

  NativeCallResult<T> _trace<R, T>(
    String apiName,
    R Function() invoke,
    T Function(R) convert, {
    Map<String, Object?> parameters = const {},
  }) =>
      traceNativeCall(
        apiName: apiName,
        platform: platform,
        technology: technology,
        parameters: parameters,
        invoke: invoke,
        convert: convert,
        classifyError: classifyAndroidError,
      );

  @override
  NativeCallResult<DeviceInfo> deviceInfo() =>
      _trace('$_bridge.device(Context)', _api.device, mapDevice);

  @override
  NativeCallResult<HardwareInfo> hardwareInfo() {
    // Hardware needs the ABI list, which lives on the device snapshot. Both
    // reads are synchronous, so composing them costs one extra JNI call.
    return _trace(
      '$_bridge.hardware(Context)',
      () => (hw: _api.hardware(), abis: _api.device().supportedAbis),
      (r) => mapHardware(r.hw, r.abis),
    );
  }

  @override
  NativeCallResult<BatteryInfo> batteryInfo() =>
      _trace('$_bridge.battery(Context)', _api.battery, mapBattery);

  @override
  NativeCallResult<StorageInfo> storageInfo() =>
      _trace('$_bridge.storage(Context)', _api.storage, mapStorage);

  @override
  NativeCallResult<SystemInfo> systemInfo() => _trace(
        '$_bridge.system(Context)',
        () => (sys: _api.system(), abis: _api.device().supportedAbis),
        (r) => mapSystem(r.sys, r.abis),
      );

  @override
  BenchmarkProbes get benchmarkProbes => BenchmarkProbes(
        ping: _api.ping,
        batteryLevel: _api.batteryLevel,
        batteryLevelSelfTimedNanos: _api.batteryLevelSelfTimedNanos,
      );

  @override
  List<NativeOperation> get operations => [
        NativeOperation(
          id: 'device',
          apiName: '$_bridge.device(Context)',
          description: 'Build.* fields and Settings.Global.DEVICE_NAME via the Kotlin facade.',
          parameters: const {'context': 'applicationContext'},
          run: deviceInfo,
        ),
        NativeOperation(
          id: 'hardware',
          apiName: '$_bridge.hardware(Context)',
          description: 'ActivityManager.MemoryInfo, DisplayManager, Runtime, /proc/cpuinfo.',
          parameters: const {'context': 'applicationContext'},
          run: hardwareInfo,
        ),
        NativeOperation(
          id: 'battery',
          apiName: '$_bridge.battery(Context)',
          description: 'BatteryManager properties + sticky ACTION_BATTERY_CHANGED intent.',
          parameters: const {'context': 'applicationContext'},
          run: batteryInfo,
        ),
        NativeOperation(
          id: 'storage',
          apiName: '$_bridge.storage(Context)',
          description: 'StatFs(filesDir) and StorageStatsManager (no permission required).',
          parameters: const {'context': 'applicationContext'},
          run: storageInfo,
        ),
        NativeOperation(
          id: 'system',
          apiName: '$_bridge.system(Context)',
          description: 'Build.VERSION, System properties, Locale, TimeZone, PackageManager.',
          parameters: const {'context': 'applicationContext'},
          run: systemInfo,
        ),
        NativeOperation(
          id: 'ping',
          apiName: '$_bridge.ping(int)',
          description: 'Returns value + 1. Pure boundary-crossing cost.',
          parameters: const {'value': 41},
          run: () => _trace('$_bridge.ping(int)', () => _api.ping(41), (int v) => v,
              parameters: const {'value': 41}),
        ),
        NativeOperation(
          id: 'batteryLevel',
          apiName: '$_bridge.batteryLevel(Context)',
          description: 'BatteryManager.getIntProperty(BATTERY_PROPERTY_CAPACITY).',
          parameters: const {'context': 'applicationContext'},
          run: () => _trace('$_bridge.batteryLevel(Context)', _api.batteryLevel, (int v) => v),
        ),
        NativeOperation(
          id: 'buildModel',
          apiName: 'android.os.Build.MODEL',
          description: 'Framework static field bound directly from android.jar (no Kotlin).',
          run: () => _trace('android.os.Build.MODEL', _api.buildModelDirect, (String? v) => v),
        ),
        NativeOperation(
          id: 'buildSdkInt',
          apiName: r'android.os.Build$VERSION.SDK_INT',
          description: 'Nested framework class bound directly from android.jar.',
          run: () => _trace(r'android.os.Build$VERSION.SDK_INT', _api.buildSdkIntDirect, (int v) => v),
        ),
        NativeOperation(
          id: 'buildSerial',
          apiName: 'android.os.Build.getSerial()',
          description: 'Restricted API: needs READ_PRIVILEGED_PHONE_STATE on API 29+. '
              'The SecurityException is rethrown in Dart as a JThrowable.',
          expectedOutcome: ExpectedOutcome.failure,
          run: () => _trace('android.os.Build.getSerial()', _api.buildSerialDirect, (String? v) => v),
        ),
        NativeOperation(
          id: 'deviceBackgroundIsolate',
          apiName: '$_bridge.device(Context) @ background isolate',
          description: 'JNI attaches any thread to the JVM, so the same call also works '
              'off the UI thread. Timing includes isolate spawn.',
          parameters: const {'context': 'applicationContext', 'isolate': 'Isolate.run'},
          isAsync: true,
          run: () {
            final factory = _isolateApiFactory;
            return traceNativeCallAsync(
              apiName: '$_bridge.device(Context) @ background isolate',
              platform: platform,
              technology: technology,
              parameters: const {'context': 'applicationContext', 'isolate': 'Isolate.run'},
              invoke: () => Isolate.run(() => factory().device()),
              convert: mapDevice,
              classifyError: classifyAndroidError,
            );
          },
        ),
      ];

  // ------------------------------------------------------------ Conversion

  static DeviceInfo mapDevice(AndroidDeviceRaw r) => DeviceInfo(
        platform: NativePlatform.android,
        manufacturer: r.manufacturer,
        model: r.model,
        modelIdentifier: r.device,
        deviceName: _blankToNull(r.deviceName),
        operatingSystem: 'Android',
        osVersion: r.osVersion,
        apiLevel: r.sdkInt,
        architecture: r.supportedAbis.isEmpty ? 'unknown' : r.supportedAbis.first,
        isPhysicalDevice: !r.isEmulator,
        physicalDeviceDetection: 'Heuristic on Build.FINGERPRINT/HARDWARE/MODEL/PRODUCT '
            '(Android has no public emulator API)',
      );

  static HardwareInfo mapHardware(AndroidHardwareRaw r, List<String> abis) => HardwareInfo(
        cpuArchitecture: abis.isEmpty ? 'unknown' : abis.first,
        supportedAbis: abis,
        cpuDescription: _blankToNull(r.cpuDescription),
        socManufacturer: _blankToNull(_unknownToNull(r.socManufacturer)),
        socModel: _blankToNull(_unknownToNull(r.socModel)),
        cpuMaxFrequencyMHz: _plausibleFrequencyMHz(r.cpuMaxFrequencyKHz),
        processorCount: r.availableProcessors,
        activeProcessorCount: null,
        performanceCores: null,
        efficiencyCores: null,
        totalMemoryBytes: r.totalMemoryBytes,
        availableMemoryBytes: r.availableMemoryBytes,
        availableMemoryScope: AvailableMemoryScope.systemWide,
        isLowMemory: r.isLowMemory,
        thermalState: null,
        screen: ScreenInfo(
          widthPx: r.screenWidthPx,
          heightPx: r.screenHeightPx,
          scaleFactor: r.densityScale,
          densityDpi: r.densityDpi,
          refreshRateHz: r.refreshRateHz > 0 ? r.refreshRateHz : null,
          supportedRefreshRatesHz: r.supportedRefreshRatesHz,
        ),
      );

  static BatteryInfo mapBattery(AndroidBatteryRaw r) => BatteryInfo(
        levelPercent: r.levelPercent >= 0 && r.levelPercent <= 100 ? r.levelPercent : null,
        status: batteryStatus(r.status),
        health: batteryHealth(r.health),
        technology: _blankToNull(r.technology),
        temperatureCelsius: r.temperatureDeciCelsius == null ? null : r.temperatureDeciCelsius! / 10,
        voltageMillivolts: r.voltageMillivolts,
        chargingSource: chargingSource(r.plugged),
        cycleCount: r.cycleCount,
        isLowPowerMode: null,
      );

  static StorageInfo mapStorage(AndroidStorageRaw r) => StorageInfo(
        appStoragePath: r.appDataPath,
        appTotalBytes: r.appVolumeTotalBytes,
        appAvailableBytes: r.appVolumeAvailableBytes,
        filesystemTotalBytes: r.deviceTotalBytes,
        filesystemFreeBytes: r.deviceFreeBytes,
        appAvailableMeaning: 'StatFs(filesDir).availableBytes: space this app can write',
        filesystemMeaning: 'StorageStatsManager (UUID_DEFAULT): whole primary storage, '
            'total reported as marketed capacity',
      );

  static SystemInfo mapSystem(AndroidSystemRaw r, List<String> abis) => SystemInfo(
        platform: NativePlatform.android,
        osName: 'Android',
        osVersion: r.osRelease,
        apiLevel: r.sdkInt,
        buildId: r.buildId,
        kernelVersion: _blankToNull(r.kernelVersion),
        architecture: abis.isEmpty ? (r.osArch ?? 'unknown') : abis.first,
        runtimeVersion: r.runtimeVersion == null ? null : 'ART ${r.runtimeVersion}',
        locale: r.locale,
        timeZone: r.timeZone,
        manufacturer: r.manufacturer,
        model: r.model,
        appIdentifier: r.packageName,
        appVersion: r.appVersionName ?? '',
        appBuildNumber: r.appVersionCode.toString(),
        uptime: Duration(milliseconds: r.uptimeMillis),
      );

  // BatteryManager.BATTERY_STATUS_*
  static BatteryChargingStatus batteryStatus(int status) => switch (status) {
        2 => BatteryChargingStatus.charging,
        3 => BatteryChargingStatus.discharging,
        4 => BatteryChargingStatus.notCharging,
        5 => BatteryChargingStatus.full,
        _ => BatteryChargingStatus.unknown,
      };

  // BatteryManager.BATTERY_HEALTH_*
  static BatteryHealth batteryHealth(int health) => switch (health) {
        2 => BatteryHealth.good,
        3 => BatteryHealth.overheat,
        4 => BatteryHealth.dead,
        5 => BatteryHealth.overVoltage,
        6 => BatteryHealth.unspecifiedFailure,
        7 => BatteryHealth.cold,
        _ => BatteryHealth.unknown,
      };

  // BatteryManager.BATTERY_PLUGGED_* bit flags.
  static ChargingSource chargingSource(int plugged) {
    if (plugged == 0) return ChargingSource.battery;
    if (plugged & 1 != 0) return ChargingSource.ac;
    if (plugged & 2 != 0) return ChargingSource.usb;
    if (plugged & 4 != 0) return ChargingSource.wireless;
    if (plugged & 8 != 0) return ChargingSource.dock;
    return ChargingSource.unknown;
  }

  /// cpuinfo_max_freq is in kHz. Emulators expose placeholder values (the
  /// arm64 AVD reports 2 kHz) and some kernels report 0; no real device CPU
  /// peaks below 100 MHz, so anything lower is treated as not exposed.
  static double? _plausibleFrequencyMHz(int? kHz) =>
      (kHz == null || kHz < 100000) ? null : kHz / 1000;

  static String? _blankToNull(String? s) => (s == null || s.trim().isEmpty) ? null : s;
  static String? _unknownToNull(String? s) =>
      (s == null || s.toLowerCase() == 'unknown') ? null : s;
}

/// Recognises Java exceptions rethrown by JNIgen as [JThrowable].
NativeError classifyAndroidError(Object error, StackTrace stack) {
  if (error is JThrowable) {
    return NativeError(
      code: 'java_exception',
      message: error.message,
      details: error.javaStackTrace,
    );
  }
  return classifyGenericError(error, stack);
}
