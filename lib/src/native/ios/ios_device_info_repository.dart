import 'dart:isolate';

import '../../domain/device_info_repository.dart';
import '../../domain/models/battery_info.dart';
import '../../domain/models/device_info.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/hardware_info.dart';
import '../../domain/models/native_call_result.dart';
import '../../domain/models/storage_info.dart';
import '../../domain/models/system_info.dart';
import '../native_call.dart';
import 'ios_native_api.dart';

/// [DeviceInfoRepository] backed by FFIgen bindings to the Swift C-ABI bridge.
class IOSDeviceInfoRepository implements DeviceInfoRepository {
  IOSDeviceInfoRepository({
    required this._api,
    this._isolateApiFactory = FfiIosNativeApi.new,
  });

  final IosNativeApi _api;
  final IosNativeApi Function() _isolateApiFactory;

  @override
  NativePlatform get platform => NativePlatform.ios;

  @override
  InteropTechnology get technology => InteropTechnology.ffigen;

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
        classifyError: classifyIosError,
      );

  Future<NativeCallResult<T>> _traceOnIsolate<R, T>(
    String apiName,
    R Function(IosNativeApi api) read,
    T Function(R) convert,
  ) {
    final factory = _isolateApiFactory;
    return traceNativeCallAsync(
      apiName: '$apiName @ background isolate',
      platform: platform,
      technology: technology,
      parameters: const {'isolate': 'Isolate.run'},
      invoke: () => Isolate.run(() => read(factory())),
      convert: convert,
      classifyError: classifyIosError,
    );
  }

  @override
  NativeCallResult<DeviceInfo> deviceInfo() => _trace(
        'ndx_get_device_info(NdxDeviceInfo*)',
        () => (device: _api.device(), arch: _api.hardware().cpuArchitecture),
        (r) => mapDevice(r.device, r.arch),
      );

  @override
  NativeCallResult<HardwareInfo> hardwareInfo() =>
      _trace('ndx_get_hardware_info(NdxHardwareInfo*)', _api.hardware, mapHardware);

  @override
  NativeCallResult<BatteryInfo> batteryInfo() =>
      _trace('ndx_get_battery_info(NdxBatteryInfo*)', _api.battery, mapBattery);

  @override
  NativeCallResult<StorageInfo> storageInfo() =>
      _trace('ndx_get_storage_info(NdxStorageInfo*)', _api.storage, mapStorage);

  @override
  NativeCallResult<SystemInfo> systemInfo() => _trace(
        'ndx_get_system_info(NdxSystemInfo*)',
        () => (system: _api.system(), device: _api.device(), arch: _api.hardware().cpuArchitecture),
        (r) => mapSystem(r.system, r.device, r.arch),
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
          apiName: 'ndx_get_device_info(NdxDeviceInfo*)',
          description: 'UIDevice + uname() via the Swift @_cdecl bridge. Main thread only.',
          parameters: const {'out': 'arena-allocated NdxDeviceInfo'},
          run: deviceInfo,
        ),
        NativeOperation(
          id: 'hardware',
          apiName: 'ndx_get_hardware_info(NdxHardwareInfo*)',
          description: 'ProcessInfo, sysctl, os_proc_available_memory, UIScreen.',
          parameters: const {'out': 'arena-allocated NdxHardwareInfo'},
          run: hardwareInfo,
        ),
        NativeOperation(
          id: 'battery',
          apiName: 'ndx_get_battery_info(NdxBatteryInfo*)',
          description: 'UIDevice.batteryLevel/batteryState (monitoring enabled on demand).',
          parameters: const {'out': 'arena-allocated NdxBatteryInfo'},
          run: batteryInfo,
        ),
        NativeOperation(
          id: 'storage',
          apiName: 'ndx_get_storage_info(NdxStorageInfo*)',
          description: 'URL volume resource values + FileManager.attributesOfFileSystem.',
          parameters: const {'out': 'arena-allocated NdxStorageInfo'},
          run: storageInfo,
        ),
        NativeOperation(
          id: 'system',
          apiName: 'ndx_get_system_info(NdxSystemInfo*)',
          description: 'ProcessInfo, uname(), Locale, TimeZone, Bundle.main.',
          parameters: const {'out': 'arena-allocated NdxSystemInfo'},
          run: systemInfo,
        ),
        NativeOperation(
          id: 'ping',
          apiName: 'ndx_ping(int32_t)',
          description: 'Returns value + 1. Pure boundary-crossing cost.',
          parameters: const {'value': 41},
          run: () => _trace('ndx_ping(int32_t)', () => _api.ping(41), (int v) => v,
              parameters: const {'value': 41}),
        ),
        NativeOperation(
          id: 'batteryLevel',
          apiName: 'ndx_battery_level()',
          description: 'UIDevice.batteryLevel (-1.0 on the simulator).',
          run: () => _trace('ndx_battery_level()', _api.batteryLevel, (double v) => v),
        ),
        NativeOperation(
          id: 'nullArgument',
          apiName: 'ndx_get_device_info(NULL)',
          description: 'Passes a NULL out-pointer. Swift returns NDX_ERROR_NULL_ARGUMENT and '
              'the message is fetched with ndx_copy_last_error().',
          parameters: const {'out': 'nullptr'},
          expectedOutcome: ExpectedOutcome.failure,
          run: () => _trace('ndx_get_device_info(NULL)', _api.deviceWithNullPointer, (_) => null,
              parameters: const {'out': 'nullptr'}),
        ),
        NativeOperation(
          id: 'deviceBackgroundIsolate',
          apiName: 'ndx_get_device_info @ background isolate',
          description: 'UIKit is main-thread only. From a background isolate the bridge '
              'refuses with NDX_ERROR_NOT_MAIN_THREAD instead of crashing.',
          parameters: const {'isolate': 'Isolate.run'},
          expectedOutcome: ExpectedOutcome.failure,
          isAsync: true,
          run: () => _traceOnIsolate('ndx_get_device_info', (api) => api.device(), (r) => r),
        ),
        NativeOperation(
          id: 'storageBackgroundIsolate',
          apiName: 'ndx_get_storage_info @ background isolate',
          description: 'Foundation file APIs are thread-safe, so this works off the main '
              'thread. Timing includes isolate spawn.',
          parameters: const {'isolate': 'Isolate.run'},
          isAsync: true,
          run: () => _traceOnIsolate('ndx_get_storage_info', (api) => api.storage(), mapStorage),
        ),
      ];

  // ------------------------------------------------------------ Conversion

  static String _modelIdentifier(IosDeviceRaw r) =>
      r.isSimulator && r.simulatorModelIdentifier.isNotEmpty ? r.simulatorModelIdentifier : r.machine;

  static DeviceInfo mapDevice(IosDeviceRaw r, String architecture) => DeviceInfo(
        platform: NativePlatform.ios,
        manufacturer: 'Apple',
        model: r.model,
        modelIdentifier: _nonEmpty(_modelIdentifier(r)),
        deviceName: _nonEmpty(r.name),
        operatingSystem: r.systemName,
        osVersion: r.systemVersion,
        apiLevel: null,
        architecture: architecture,
        isPhysicalDevice: !r.isSimulator,
        physicalDeviceDetection: 'Compile-time targetEnvironment(simulator)',
      );

  static HardwareInfo mapHardware(IosHardwareRaw r) => HardwareInfo(
        cpuArchitecture: r.cpuArchitecture,
        supportedAbis: [r.cpuArchitecture],
        cpuDescription: _nonEmpty(r.cpuBrand),
        socManufacturer: 'Apple',
        socModel: null,
        cpuMaxFrequencyMHz: null,
        processorCount: r.processorCount,
        activeProcessorCount: r.activeProcessorCount,
        performanceCores: _nonNegative(r.performanceCores),
        efficiencyCores: _nonNegative(r.efficiencyCores),
        totalMemoryBytes: r.physicalMemoryBytes,
        availableMemoryBytes: _nonNegative(r.appAvailableMemoryBytes),
        availableMemoryScope: AvailableMemoryScope.appHeadroom,
        isLowMemory: null,
        thermalState: switch (r.thermalState) {
          0 => ThermalState.nominal,
          1 => ThermalState.fair,
          2 => ThermalState.serious,
          3 => ThermalState.critical,
          _ => null,
        },
        screen: r.maximumFramesPerSecond < 0
            ? null
            : ScreenInfo(
                widthPx: r.screenNativeWidthPx,
                heightPx: r.screenNativeHeightPx,
                scaleFactor: r.screenScale,
                densityDpi: null,
                refreshRateHz: r.maximumFramesPerSecond.toDouble(),
                supportedRefreshRatesHz: const [],
              ),
      );

  static BatteryInfo mapBattery(IosBatteryRaw r) => BatteryInfo(
        levelPercent: r.level < 0 ? null : (r.level * 100).round().clamp(0, 100),
        status: batteryState(r.state),
        health: null,
        technology: null,
        temperatureCelsius: null,
        voltageMillivolts: null,
        chargingSource: null,
        cycleCount: null,
        isLowPowerMode: r.isLowPowerModeEnabled,
      );

  static StorageInfo mapStorage(IosStorageRaw r) {
    final important = r.volumeAvailableForImportantBytes;
    return StorageInfo(
      appStoragePath: r.homePath,
      appTotalBytes: r.volumeTotalBytes,
      appAvailableBytes: important >= 0 ? important : r.volumeAvailableBytes,
      filesystemTotalBytes: _nonNegative(r.fileSystemSizeBytes),
      filesystemFreeBytes: _nonNegative(r.fileSystemFreeBytes),
      appAvailableMeaning: important >= 0
          ? 'volumeAvailableCapacityForImportantUsage: space iOS will make available '
              'for user-initiated writes (may purge caches)'
          : 'volumeAvailableCapacity: currently free space',
      filesystemMeaning: 'FileManager.attributesOfFileSystem systemSize/systemFreeSize',
    );
  }

  static SystemInfo mapSystem(IosSystemRaw r, IosDeviceRaw device, String architecture) =>
      SystemInfo(
        platform: NativePlatform.ios,
        osName: r.systemName,
        osVersion: r.systemVersion,
        apiLevel: null,
        buildId: r.osVersionString,
        kernelVersion: _nonEmpty('Darwin ${r.kernelRelease}'.trim()),
        architecture: architecture,
        runtimeVersion: null,
        locale: r.locale,
        timeZone: r.timeZone,
        manufacturer: 'Apple',
        model: _nonEmpty(_modelIdentifier(device)) ?? device.model,
        appIdentifier: r.bundleIdentifier,
        appVersion: r.appVersion,
        appBuildNumber: r.appBuild,
        uptime: Duration(milliseconds: (r.systemUptimeSeconds * 1000).round()),
      );

  // UIDevice.BatteryState raw values.
  static BatteryChargingStatus batteryState(int state) => switch (state) {
        1 => BatteryChargingStatus.discharging,
        2 => BatteryChargingStatus.charging,
        3 => BatteryChargingStatus.full,
        _ => BatteryChargingStatus.unknown,
      };

  static String? _nonEmpty(String s) => s.trim().isEmpty ? null : s;
  static int? _nonNegative(int v) => v < 0 ? null : v;
}

NativeError classifyIosError(Object error, StackTrace stack) {
  if (error is IosBridgeException) {
    return NativeError(code: error.code, message: error.message);
  }
  return classifyGenericError(error, stack);
}
