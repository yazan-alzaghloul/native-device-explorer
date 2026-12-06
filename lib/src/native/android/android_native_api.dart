// Native Interoperability Layer (Android).
//
// [AndroidNativeApi] is the seam between hand-written Dart and the
// JNIgen-generated bindings. It returns plain Dart records ("raw" snapshots
// mirroring the Kotlin classes) so that everything above it, including the
// conversion to domain models, can be unit-tested with a fake.
import 'package:jni/jni.dart';
import 'package:jni_flutter/jni_flutter.dart';

import 'generated/android_bindings.g.dart';

typedef AndroidDeviceRaw = ({
  String manufacturer,
  String brand,
  String model,
  String device,
  String product,
  String hardware,
  String? deviceName,
  String osVersion,
  int sdkInt,
  String? securityPatch,
  List<String> supportedAbis,
  bool isEmulator,
});

typedef AndroidHardwareRaw = ({
  int availableProcessors,
  String? socManufacturer,
  String? socModel,
  String? cpuDescription,
  int? cpuMaxFrequencyKHz,
  int totalMemoryBytes,
  int availableMemoryBytes,
  int lowMemoryThresholdBytes,
  bool isLowMemory,
  int screenWidthPx,
  int screenHeightPx,
  int densityDpi,
  double densityScale,
  double refreshRateHz,
  List<double> supportedRefreshRatesHz,
});

typedef AndroidBatteryRaw = ({
  int levelPercent,
  int status,
  int health,
  int plugged,
  String? technology,
  int? temperatureDeciCelsius,
  int? voltageMillivolts,
  bool isCharging,
  int? cycleCount,
});

typedef AndroidStorageRaw = ({
  String appDataPath,
  int appVolumeTotalBytes,
  int appVolumeAvailableBytes,
  int appVolumeFreeBytes,
  int? deviceTotalBytes,
  int? deviceFreeBytes,
});

typedef AndroidSystemRaw = ({
  int sdkInt,
  String osRelease,
  String buildId,
  String? kernelVersion,
  String? osArch,
  String? runtimeVersion,
  String locale,
  String timeZone,
  String manufacturer,
  String model,
  String packageName,
  String? appVersionName,
  int appVersionCode,
  int uptimeMillis,
});

abstract interface class AndroidNativeApi {
  AndroidDeviceRaw device();
  AndroidHardwareRaw hardware();
  AndroidBatteryRaw battery();
  AndroidStorageRaw storage();
  AndroidSystemRaw system();

  int ping(int value);
  int batteryLevel();
  int batteryLevelSelfTimedNanos();

  // Direct framework bindings (android.os.Build, no Kotlin in between).
  String? buildModelDirect();
  int buildSdkIntDirect();

  /// android.os.Build.getSerial(): requires READ_PRIVILEGED_PHONE_STATE on
  /// API 29+, so it throws SecurityException for ordinary apps.
  String? buildSerialDirect();
}

/// The real implementation, backed by JNIgen bindings.
///
/// Every Java object handed to Dart holds a JNI global reference. They are
/// released eagerly (`releaseOriginal: true` / `release()`) instead of waiting
/// for the finalizer, which matters when the benchmark makes 10,000 calls.
class JniAndroidNativeApi implements AndroidNativeApi {
  JniAndroidNativeApi() : _context = androidApplicationContext.as(Context.type);

  final Context _context;

  @override
  AndroidDeviceRaw device() {
    final s = DeviceInfoBridge.device(_context);
    try {
      return (
        manufacturer: s.manufacturer.toDartString(releaseOriginal: true),
        brand: s.brand.toDartString(releaseOriginal: true),
        model: s.model.toDartString(releaseOriginal: true),
        device: s.device.toDartString(releaseOriginal: true),
        product: s.product.toDartString(releaseOriginal: true),
        hardware: s.hardware.toDartString(releaseOriginal: true),
        deviceName: s.deviceName?.toDartString(releaseOriginal: true),
        osVersion: s.osVersion.toDartString(releaseOriginal: true),
        sdkInt: s.sdkInt,
        securityPatch: s.securityPatch?.toDartString(releaseOriginal: true),
        supportedAbis: _strings(s.supportedAbis),
        isEmulator: s.isEmulator,
      );
    } finally {
      s.release();
    }
  }

  @override
  AndroidHardwareRaw hardware() {
    final s = DeviceInfoBridge.hardware(_context);
    try {
      final rates = s.supportedRefreshRatesHz;
      final rateList = rates.getRange(0, rates.length).toList();
      rates.release();
      return (
        availableProcessors: s.availableProcessors,
        socManufacturer: s.socManufacturer?.toDartString(releaseOriginal: true),
        socModel: s.socModel?.toDartString(releaseOriginal: true),
        cpuDescription: s.cpuDescription?.toDartString(releaseOriginal: true),
        cpuMaxFrequencyKHz: s.cpuMaxFrequencyKHz?.toDartInt(releaseOriginal: true),
        totalMemoryBytes: s.totalMemoryBytes,
        availableMemoryBytes: s.availableMemoryBytes,
        lowMemoryThresholdBytes: s.lowMemoryThresholdBytes,
        isLowMemory: s.isLowMemory,
        screenWidthPx: s.screenWidthPx,
        screenHeightPx: s.screenHeightPx,
        densityDpi: s.densityDpi,
        densityScale: s.densityScale,
        refreshRateHz: s.refreshRateHz,
        supportedRefreshRatesHz: rateList,
      );
    } finally {
      s.release();
    }
  }

  @override
  AndroidBatteryRaw battery() {
    final s = DeviceInfoBridge.battery(_context);
    try {
      return (
        levelPercent: s.levelPercent,
        status: s.status,
        health: s.health,
        plugged: s.plugged,
        technology: s.technology?.toDartString(releaseOriginal: true),
        temperatureDeciCelsius: s.temperatureDeciCelsius?.toDartInt(releaseOriginal: true),
        voltageMillivolts: s.voltageMillivolts?.toDartInt(releaseOriginal: true),
        isCharging: s.isCharging,
        cycleCount: s.cycleCount?.toDartInt(releaseOriginal: true),
      );
    } finally {
      s.release();
    }
  }

  @override
  AndroidStorageRaw storage() {
    final s = DeviceInfoBridge.storage(_context);
    try {
      return (
        appDataPath: s.appDataPath.toDartString(releaseOriginal: true),
        appVolumeTotalBytes: s.appVolumeTotalBytes,
        appVolumeAvailableBytes: s.appVolumeAvailableBytes,
        appVolumeFreeBytes: s.appVolumeFreeBytes,
        deviceTotalBytes: s.deviceTotalBytes?.toDartInt(releaseOriginal: true),
        deviceFreeBytes: s.deviceFreeBytes?.toDartInt(releaseOriginal: true),
      );
    } finally {
      s.release();
    }
  }

  @override
  AndroidSystemRaw system() {
    final s = DeviceInfoBridge.system(_context);
    try {
      return (
        sdkInt: s.sdkInt,
        osRelease: s.osRelease.toDartString(releaseOriginal: true),
        buildId: s.buildId.toDartString(releaseOriginal: true),
        kernelVersion: s.kernelVersion?.toDartString(releaseOriginal: true),
        osArch: s.osArch?.toDartString(releaseOriginal: true),
        runtimeVersion: s.runtimeVersion?.toDartString(releaseOriginal: true),
        locale: s.locale.toDartString(releaseOriginal: true),
        timeZone: s.timeZone.toDartString(releaseOriginal: true),
        manufacturer: s.manufacturer.toDartString(releaseOriginal: true),
        model: s.model.toDartString(releaseOriginal: true),
        packageName: s.packageName.toDartString(releaseOriginal: true),
        appVersionName: s.appVersionName?.toDartString(releaseOriginal: true),
        appVersionCode: s.appVersionCode,
        uptimeMillis: s.uptimeMillis,
      );
    } finally {
      s.release();
    }
  }

  @override
  int ping(int value) => DeviceInfoBridge.ping(value);

  @override
  int batteryLevel() => DeviceInfoBridge.batteryLevel(_context);

  @override
  int batteryLevelSelfTimedNanos() => DeviceInfoBridge.batteryLevelSelfTimedNanos(_context);

  @override
  String? buildModelDirect() => Build.MODEL?.toDartString(releaseOriginal: true);

  @override
  int buildSdkIntDirect() => Build$VERSION.SDK_INT;

  @override
  String? buildSerialDirect() => Build.serial?.toDartString(releaseOriginal: true);

  static List<String> _strings(JArray<JString> array) {
    try {
      return [
        for (var i = 0; i < array.length; i++) array[i].toDartString(releaseOriginal: true),
      ];
    } finally {
      array.release();
    }
  }
}
