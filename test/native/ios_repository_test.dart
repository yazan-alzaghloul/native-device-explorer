import 'package:flutter_test/flutter_test.dart';
import 'package:native_device_explorer/src/domain/device_info_repository.dart';
import 'package:native_device_explorer/src/domain/models/enums.dart';
import 'package:native_device_explorer/src/domain/models/native_call_result.dart';
import 'package:native_device_explorer/src/native/ios/ios_device_info_repository.dart';
import 'package:native_device_explorer/src/native/ios/ios_native_api.dart';

import '../support/fakes.dart';

void main() {
  late FakeIosNativeApi api;
  late IOSDeviceInfoRepository repo;

  setUp(() {
    api = FakeIosNativeApi();
    repo = IOSDeviceInfoRepository(api: api, isolateApiFactory: FakeIosNativeApi.new);
  });

  test('identifies itself as iOS / FFIgen', () {
    expect(repo.platform, NativePlatform.ios);
    expect(repo.technology, InteropTechnology.ffigen);
    expect(repo.deviceInfo().apiName, 'ndx_get_device_info(NdxDeviceInfo*)');
  });

  group('native data conversion', () {
    test('simulator: identifier from SIMULATOR_MODEL_IDENTIFIER, not physical', () {
      final d = repo.deviceInfo().requireValue;
      expect(d.manufacturer, 'Apple');
      expect(d.modelIdentifier, 'iPhone18,1');
      expect(d.isPhysicalDevice, isFalse);
      expect(d.apiLevel, isNull);
      expect(d.architecture, 'arm64');
    });

    test('device: identifier from uname().machine', () {
      final base = api.onDevice();
      api.onDevice = () => (
            model: base.model, localizedModel: base.localizedModel, name: base.name,
            systemName: base.systemName, systemVersion: base.systemVersion, machine: 'iPhone17,1',
            simulatorModelIdentifier: '', userInterfaceIdiom: 0, isSimulator: false,
          );
      final d = repo.deviceInfo().requireValue;
      expect(d.modelIdentifier, 'iPhone17,1');
      expect(d.isPhysicalDevice, isTrue);
    });

    test('hardware: -1 sentinels become null, thermal state maps', () {
      final h = repo.hardwareInfo().requireValue;
      expect(h.availableMemoryBytes, isNull);
      expect(h.availableMemoryScope, AvailableMemoryScope.appHeadroom);
      expect(h.cpuDescription, isNull, reason: 'empty brand string');
      expect(h.thermalState, ThermalState.fair);
      expect(h.performanceCores, 2);
      expect(h.screen!.widthPx, 1206);
      expect(h.screen!.densityDpi, isNull);
      expect(h.screen!.refreshRateHz, 120);
    });

    test('no window scene yet → screen is null', () {
      final base = api.onHardware();
      api.onHardware = () => (
            cpuArchitecture: base.cpuArchitecture, cpuBrand: base.cpuBrand, processorCount: 6,
            activeProcessorCount: 6, performanceCores: -1, efficiencyCores: -1,
            physicalMemoryBytes: base.physicalMemoryBytes, appAvailableMemoryBytes: 1 << 30,
            thermalState: 9, screenWidthPoints: -1, screenHeightPoints: -1, screenScale: -1,
            screenNativeScale: -1, screenNativeWidthPx: -1, screenNativeHeightPx: -1,
            maximumFramesPerSecond: -1,
          );
      final h = repo.hardwareInfo().requireValue;
      expect(h.screen, isNull);
      expect(h.performanceCores, isNull);
      expect(h.thermalState, isNull);
      expect(h.availableMemoryBytes, 1 << 30);
    });

    test('battery: unknown level on simulator, state mapping', () {
      final b = repo.batteryInfo().requireValue;
      expect(b.levelPercent, isNull);
      expect(b.status, BatteryChargingStatus.unknown);
      expect(b.health, isNull, reason: 'not exposed by iOS public APIs');
      expect(b.temperatureCelsius, isNull);
      expect(b.isLowPowerMode, isFalse);

      api.onBattery = () => (level: 0.456, state: 2, isLowPowerModeEnabled: true);
      final charging = repo.batteryInfo().requireValue;
      expect(charging.levelPercent, 46);
      expect(charging.status, BatteryChargingStatus.charging);
      expect(
        [0, 1, 2, 3].map(IOSDeviceInfoRepository.batteryState),
        [
          BatteryChargingStatus.unknown, BatteryChargingStatus.discharging,
          BatteryChargingStatus.charging, BatteryChargingStatus.full,
        ],
      );
    });

    test('storage prefers "important usage" capacity, falls back when unavailable', () {
      expect(repo.storageInfo().requireValue.appAvailableBytes, 60000000000);
      api.onStorage = () => (
            homePath: '/h', volumeTotalBytes: 100, volumeAvailableBytes: 40,
            volumeAvailableForImportantBytes: -1, volumeAvailableForOpportunisticBytes: -1,
            fileSystemSizeBytes: -1, fileSystemFreeBytes: -1,
          );
      final s = repo.storageInfo().requireValue;
      expect(s.appAvailableBytes, 40);
      expect(s.filesystemTotalBytes, isNull);
      expect(s.filesystemUsagePercent, isNull);
    });

    test('system', () {
      final s = repo.systemInfo().requireValue;
      expect(s.kernelVersion, 'Darwin 25.1.0');
      expect(s.model, 'iPhone18,1');
      expect(s.appBuildNumber, '1');
      expect(s.uptime, const Duration(milliseconds: 90500));
    });
  });

  group('error handling', () {
    test('IosBridgeException status codes map to stable error codes', () {
      api.onDevice = () => throw const IosBridgeException(2, 'UIDevice must be read on the main thread');
      final r = repo.deviceInfo();
      expect(r.status, NativeCallStatus.failure);
      expect(r.error!.code, 'not_main_thread');
      expect(const IosBridgeException(1, '').code, 'null_argument');
      expect(const IosBridgeException(3, '').code, 'internal');
      expect(const IosBridgeException(42, '').code, 'status_42');
    });

    test('NULL-argument demo operation fails as expected', () {
      final op = repo.operations.firstWhere((o) => o.id == 'nullArgument');
      final r = op.run() as NativeCallResult<Object?>;
      expect(op.expectedOutcome, ExpectedOutcome.failure);
      expect(r.error!.code, 'null_argument');
    });

    test('conversion errors are reported separately from native errors', () {
      api.onBattery = () => (level: double.nan, state: 0, isLowPowerModeEnabled: false);
      final r = repo.batteryInfo();
      expect(r.status, NativeCallStatus.failure);
      expect(r.error!.code, 'conversion_error');
      expect(r.rawResponse, isNull);
    });
  });

  test('repeated calls return equal values', () {
    final first = repo.systemInfo().requireValue;
    for (var i = 0; i < 500; i++) {
      expect(repo.systemInfo().requireValue, first);
    }
  });
}
