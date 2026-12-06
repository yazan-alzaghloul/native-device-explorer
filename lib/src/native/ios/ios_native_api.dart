// Native Interoperability Layer (iOS).
//
// [IosNativeApi] is the seam between hand-written Dart and the FFIgen
// bindings. Structs are allocated in a Dart-owned arena, filled by Swift,
// copied into Dart records and freed when the arena closes, so no native
// memory outlives a call.
import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';

import 'generated/ios_bindings.g.dart';

typedef IosDeviceRaw = ({
  String model,
  String localizedModel,
  String name,
  String systemName,
  String systemVersion,
  String machine,
  String simulatorModelIdentifier,
  int userInterfaceIdiom,
  bool isSimulator,
});

typedef IosHardwareRaw = ({
  String cpuArchitecture,
  String cpuBrand,
  int processorCount,
  int activeProcessorCount,
  int performanceCores,
  int efficiencyCores,
  int physicalMemoryBytes,
  int appAvailableMemoryBytes,
  int thermalState,
  double screenWidthPoints,
  double screenHeightPoints,
  double screenScale,
  double screenNativeScale,
  int screenNativeWidthPx,
  int screenNativeHeightPx,
  int maximumFramesPerSecond,
});

typedef IosBatteryRaw = ({double level, int state, bool isLowPowerModeEnabled});

typedef IosStorageRaw = ({
  String homePath,
  int volumeTotalBytes,
  int volumeAvailableBytes,
  int volumeAvailableForImportantBytes,
  int volumeAvailableForOpportunisticBytes,
  int fileSystemSizeBytes,
  int fileSystemFreeBytes,
});

typedef IosSystemRaw = ({
  String systemName,
  String systemVersion,
  String osVersionString,
  String kernelRelease,
  String kernelVersion,
  String machine,
  String locale,
  String timeZone,
  String bundleIdentifier,
  String appVersion,
  String appBuild,
  int osMajor,
  int osMinor,
  int osPatch,
  double systemUptimeSeconds,
});

/// A non-OK NdxStatus returned by the Swift bridge.
class IosBridgeException implements Exception {
  const IosBridgeException(this.status, this.message);
  final int status;
  final String message;

  String get code => switch (status) {
        NDX_ERROR_NULL_ARGUMENT => 'null_argument',
        NDX_ERROR_NOT_MAIN_THREAD => 'not_main_thread',
        NDX_ERROR_INTERNAL => 'internal',
        _ => 'status_$status',
      };

  @override
  String toString() => 'IosBridgeException($code): $message';
}

abstract interface class IosNativeApi {
  IosDeviceRaw device();
  IosHardwareRaw hardware();
  IosBatteryRaw battery();
  IosStorageRaw storage();
  IosSystemRaw system();

  int ping(int value);
  double batteryLevel();
  int batteryLevelSelfTimedNanos();

  /// Calls ndx_get_device_info(NULL) to demonstrate status-code error handling.
  void deviceWithNullPointer();
}

class FfiIosNativeApi implements IosNativeApi {
  const FfiIosNativeApi();

  @override
  IosDeviceRaw device() => using((arena) {
        final p = arena<NdxDeviceInfo>();
        _check(ndx_get_device_info(p));
        final s = p.ref;
        return (
          model: s.model.string,
          localizedModel: s.localizedModel.string,
          name: s.name.string,
          systemName: s.systemName.string,
          systemVersion: s.systemVersion.string,
          machine: s.machine.string,
          simulatorModelIdentifier: s.simulatorModelIdentifier.string,
          userInterfaceIdiom: s.userInterfaceIdiom,
          isSimulator: s.isSimulator,
        );
      });

  @override
  IosHardwareRaw hardware() => using((arena) {
        final p = arena<NdxHardwareInfo>();
        _check(ndx_get_hardware_info(p));
        final s = p.ref;
        return (
          cpuArchitecture: s.cpuArchitecture.string,
          cpuBrand: s.cpuBrand.string,
          processorCount: s.processorCount,
          activeProcessorCount: s.activeProcessorCount,
          performanceCores: s.performanceCores,
          efficiencyCores: s.efficiencyCores,
          physicalMemoryBytes: s.physicalMemoryBytes,
          appAvailableMemoryBytes: s.appAvailableMemoryBytes,
          thermalState: s.thermalState,
          screenWidthPoints: s.screenWidthPoints,
          screenHeightPoints: s.screenHeightPoints,
          screenScale: s.screenScale,
          screenNativeScale: s.screenNativeScale,
          screenNativeWidthPx: s.screenNativeWidthPx,
          screenNativeHeightPx: s.screenNativeHeightPx,
          maximumFramesPerSecond: s.maximumFramesPerSecond,
        );
      });

  @override
  IosBatteryRaw battery() => using((arena) {
        final p = arena<NdxBatteryInfo>();
        _check(ndx_get_battery_info(p));
        final s = p.ref;
        return (level: s.level, state: s.state, isLowPowerModeEnabled: s.isLowPowerModeEnabled);
      });

  @override
  IosStorageRaw storage() => using((arena) {
        final p = arena<NdxStorageInfo>();
        _check(ndx_get_storage_info(p));
        final s = p.ref;
        return (
          homePath: s.homePath.string,
          volumeTotalBytes: s.volumeTotalBytes,
          volumeAvailableBytes: s.volumeAvailableBytes,
          volumeAvailableForImportantBytes: s.volumeAvailableForImportantBytes,
          volumeAvailableForOpportunisticBytes: s.volumeAvailableForOpportunisticBytes,
          fileSystemSizeBytes: s.fileSystemSizeBytes,
          fileSystemFreeBytes: s.fileSystemFreeBytes,
        );
      });

  @override
  IosSystemRaw system() => using((arena) {
        final p = arena<NdxSystemInfo>();
        _check(ndx_get_system_info(p));
        final s = p.ref;
        return (
          systemName: s.systemName.string,
          systemVersion: s.systemVersion.string,
          osVersionString: s.osVersionString.string,
          kernelRelease: s.kernelRelease.string,
          kernelVersion: s.kernelVersion.string,
          machine: s.machine.string,
          locale: s.locale.string,
          timeZone: s.timeZone.string,
          bundleIdentifier: s.bundleIdentifier.string,
          appVersion: s.appVersion.string,
          appBuild: s.appBuild.string,
          osMajor: s.osMajor,
          osMinor: s.osMinor,
          osPatch: s.osPatch,
          systemUptimeSeconds: s.systemUptimeSeconds,
        );
      });

  @override
  int ping(int value) => ndx_ping(value);

  @override
  double batteryLevel() => ndx_battery_level();

  @override
  int batteryLevelSelfTimedNanos() => ndx_battery_level_self_timed_ns();

  @override
  void deviceWithNullPointer() => _check(ndx_get_device_info(nullptr));

  static void _check(int status) {
    if (status == NDX_OK) return;
    final message = using((arena) {
      const capacity = 512;
      final buffer = arena<Char>(capacity);
      ndx_copy_last_error(buffer, capacity);
      return buffer.cast<Utf8>().toDartString();
    });
    throw IosBridgeException(status, message);
  }
}

extension on Array<Char> {
  /// Decodes a NUL-terminated UTF-8 C string stored in a fixed-size array.
  String get string {
    final bytes = elements;
    final end = bytes.indexOf(0);
    return utf8.decode(
      [for (final b in end < 0 ? bytes : bytes.sublist(0, end)) b & 0xff],
      allowMalformed: true,
    );
  }
}
