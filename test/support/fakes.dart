import 'package:native_device_explorer/src/native/android/android_native_api.dart';
import 'package:native_device_explorer/src/native/ios/ios_native_api.dart';

/// Configurable stand-in for the JNIgen-backed API. Each field can be swapped
/// for a closure that throws, to exercise error paths.
class FakeAndroidNativeApi implements AndroidNativeApi {
  FakeAndroidNativeApi();

  int callCount = 0;

  AndroidDeviceRaw Function() onDevice = () => (
        manufacturer: 'Google',
        brand: 'google',
        model: 'Pixel 8',
        device: 'shiba',
        product: 'shiba',
        hardware: 'zuma',
        deviceName: 'My Pixel',
        osVersion: '15',
        sdkInt: 35,
        securityPatch: '2026-11-05',
        supportedAbis: ['arm64-v8a', 'armeabi-v7a'],
        isEmulator: false,
      );

  AndroidHardwareRaw Function() onHardware = () => (
        availableProcessors: 9,
        socManufacturer: 'Google',
        socModel: 'Tensor G3',
        cpuDescription: null,
        cpuMaxFrequencyKHz: 2910000,
        totalMemoryBytes: 8 * 1024 * 1024 * 1024,
        availableMemoryBytes: 2 * 1024 * 1024 * 1024,
        lowMemoryThresholdBytes: 200000000,
        isLowMemory: false,
        screenWidthPx: 1080,
        screenHeightPx: 2400,
        densityDpi: 420,
        densityScale: 2.625,
        refreshRateHz: 120.0,
        supportedRefreshRatesHz: [60.0, 120.0],
      );

  AndroidBatteryRaw Function() onBattery = () => (
        levelPercent: 82,
        status: 2,
        health: 2,
        plugged: 2,
        technology: 'Li-ion',
        temperatureDeciCelsius: 315,
        voltageMillivolts: 4123,
        isCharging: true,
        cycleCount: 120,
      );

  AndroidStorageRaw Function() onStorage = () => (
        appDataPath: '/data/user/0/dev.ndx/files',
        appVolumeTotalBytes: 100000,
        appVolumeAvailableBytes: 25000,
        appVolumeFreeBytes: 30000,
        deviceTotalBytes: 128000000000,
        deviceFreeBytes: 32000000000,
      );

  AndroidSystemRaw Function() onSystem = () => (
        sdkInt: 35,
        osRelease: '15',
        buildId: 'AP4A.250105.002',
        kernelVersion: '6.1.75-android14',
        osArch: 'aarch64',
        runtimeVersion: '2.1.0',
        locale: 'en-US',
        timeZone: 'Europe/Berlin',
        manufacturer: 'Google',
        model: 'Pixel 8',
        packageName: 'dev.ndx.native_device_explorer',
        appVersionName: '1.0.0',
        appVersionCode: 1,
        uptimeMillis: 3723000,
      );

  @override
  AndroidDeviceRaw device() {
    callCount++;
    return onDevice();
  }

  @override
  AndroidHardwareRaw hardware() => onHardware();
  @override
  AndroidBatteryRaw battery() => onBattery();
  @override
  AndroidStorageRaw storage() => onStorage();
  @override
  AndroidSystemRaw system() => onSystem();
  @override
  int ping(int value) => value + 1;
  @override
  int batteryLevel() => 82;
  @override
  int batteryLevelSelfTimedNanos() => 1500;
  @override
  String? buildModelDirect() => 'Pixel 8';
  @override
  int buildSdkIntDirect() => 35;
  @override
  String? buildSerialDirect() => throw StateError('SecurityException (simulated)');
}

class FakeIosNativeApi implements IosNativeApi {
  FakeIosNativeApi();

  IosDeviceRaw Function() onDevice = () => (
        model: 'iPhone',
        localizedModel: 'iPhone',
        name: 'iPhone',
        systemName: 'iOS',
        systemVersion: '26.1',
        machine: 'arm64',
        simulatorModelIdentifier: 'iPhone18,1',
        userInterfaceIdiom: 0,
        isSimulator: true,
      );

  IosHardwareRaw Function() onHardware = () => (
        cpuArchitecture: 'arm64',
        cpuBrand: '',
        processorCount: 6,
        activeProcessorCount: 6,
        performanceCores: 2,
        efficiencyCores: 4,
        physicalMemoryBytes: 8 * 1024 * 1024 * 1024,
        appAvailableMemoryBytes: -1,
        thermalState: 1,
        screenWidthPoints: 402,
        screenHeightPoints: 874,
        screenScale: 3,
        screenNativeScale: 3,
        screenNativeWidthPx: 1206,
        screenNativeHeightPx: 2622,
        maximumFramesPerSecond: 120,
      );

  IosBatteryRaw Function() onBattery = () => (level: -1.0, state: 0, isLowPowerModeEnabled: false);

  IosStorageRaw Function() onStorage = () => (
        homePath: '/var/mobile/Containers/Data/Application/X',
        volumeTotalBytes: 256000000000,
        volumeAvailableBytes: 50000000000,
        volumeAvailableForImportantBytes: 60000000000,
        volumeAvailableForOpportunisticBytes: 40000000000,
        fileSystemSizeBytes: 256000000000,
        fileSystemFreeBytes: 50000000000,
      );

  IosSystemRaw Function() onSystem = () => (
        systemName: 'iOS Simulator',
        systemVersion: '26.1.0',
        osVersionString: 'Version 26.1 (Build 23B80)',
        kernelRelease: '25.1.0',
        kernelVersion: 'Darwin Kernel Version 25.1.0',
        machine: 'arm64',
        locale: 'en_US',
        timeZone: 'America/New_York',
        bundleIdentifier: 'dev.ndx.nativeDeviceExplorer',
        appVersion: '1.0.0',
        appBuild: '1',
        osMajor: 26,
        osMinor: 1,
        osPatch: 0,
        systemUptimeSeconds: 90.5,
      );

  @override
  IosDeviceRaw device() => onDevice();
  @override
  IosHardwareRaw hardware() => onHardware();
  @override
  IosBatteryRaw battery() => onBattery();
  @override
  IosStorageRaw storage() => onStorage();
  @override
  IosSystemRaw system() => onSystem();
  @override
  int ping(int value) => value + 1;
  @override
  double batteryLevel() => -1;
  @override
  int batteryLevelSelfTimedNanos() => 900;
  @override
  void deviceWithNullPointer() => throw const IosBridgeException(1, 'out is NULL');
}
