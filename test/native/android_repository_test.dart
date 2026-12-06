import 'package:flutter_test/flutter_test.dart';
import 'package:native_device_explorer/src/domain/device_info_repository.dart';
import 'package:native_device_explorer/src/domain/models/enums.dart';
import 'package:native_device_explorer/src/domain/models/native_call_result.dart';
import 'package:native_device_explorer/src/native/android/android_device_info_repository.dart';

import '../support/fakes.dart';

void main() {
  late FakeAndroidNativeApi api;
  late AndroidDeviceInfoRepository repo;

  setUp(() {
    api = FakeAndroidNativeApi();
    repo = AndroidDeviceInfoRepository(
      api: api,
      isolateApiFactory: FakeAndroidNativeApi.new,
    );
  });

  test('identifies itself as Android / JNIgen', () {
    expect(repo.platform, NativePlatform.android);
    expect(repo.technology, InteropTechnology.jnigen);
    final r = repo.deviceInfo();
    expect(r.platform, NativePlatform.android);
    expect(r.technology, InteropTechnology.jnigen);
    expect(r.apiName, contains('DeviceInfoBridge.device'));
  });

  group('native data conversion', () {
    test('device', () {
      final d = repo.deviceInfo().requireValue;
      expect(d.model, 'Pixel 8');
      expect(d.modelIdentifier, 'shiba');
      expect(d.apiLevel, 35);
      expect(d.architecture, 'arm64-v8a');
      expect(d.isPhysicalDevice, isTrue);
    });

    test('emulator flag inverts to isPhysicalDevice=false', () {
      final base = api.onDevice();
      api.onDevice = () => (
        manufacturer: base.manufacturer,
        brand: base.brand,
        model: 'sdk_gphone64_arm64',
        device: 'emu64a',
        product: 'sdk_gphone64_arm64',
        hardware: 'ranchu',
        deviceName: '  ',
        osVersion: '13',
        sdkInt: 33,
        securityPatch: null,
        supportedAbis: <String>[],
        isEmulator: true,
      );
      final d = repo.deviceInfo().requireValue;
      expect(d.isPhysicalDevice, isFalse);
      expect(d.deviceName, isNull, reason: 'blank names become null');
      expect(d.architecture, 'unknown', reason: 'empty ABI list is handled');
    });

    test('hardware: kHz → MHz, refresh rates, systemWide memory', () {
      final h = repo.hardwareInfo().requireValue;
      expect(h.cpuMaxFrequencyMHz, 2910);
      expect(h.supportedAbis, ['arm64-v8a', 'armeabi-v7a']);
      expect(h.availableMemoryScope, AvailableMemoryScope.systemWide);
      expect(h.screen!.densityDpi, 420);
      expect(h.screen!.supportedRefreshRatesHz, [60.0, 120.0]);
      expect(h.activeProcessorCount, isNull);
    });

    test(
      'hardware: placeholder max frequencies (0, emulator 2 kHz) mean unknown',
      () {
        for (final kHz in [0, 2]) {
          final base = api.onHardware();
          api.onHardware = () => (
            availableProcessors: base.availableProcessors,
            socManufacturer: null,
            socModel: null,
            cpuDescription: null,
            cpuMaxFrequencyKHz: kHz,
            totalMemoryBytes: base.totalMemoryBytes,
            availableMemoryBytes: base.availableMemoryBytes,
            lowMemoryThresholdBytes: 0,
            isLowMemory: false,
            screenWidthPx: 1080,
            screenHeightPx: 2400,
            densityDpi: 420,
            densityScale: 2.625,
            refreshRateHz: 0,
            supportedRefreshRatesHz: <double>[],
          );
          final h = repo.hardwareInfo().requireValue;
          expect(h.cpuMaxFrequencyMHz, isNull, reason: '$kHz kHz');
          expect(h.screen!.refreshRateHz, isNull);
        }
      },
    );

    test('battery: deci-degrees → °C, constants → enums', () {
      final b = repo.batteryInfo().requireValue;
      expect(b.temperatureCelsius, closeTo(31.5, 1e-9));
      expect(b.status, BatteryChargingStatus.charging);
      expect(b.health, BatteryHealth.good);
      expect(b.chargingSource, ChargingSource.usb);
      expect(
        b.isLowPowerMode,
        isNull,
        reason: 'not part of the Android facade',
      );
    });

    test('BatteryManager constant tables', () {
      expect(
        [1, 2, 3, 4, 5, 99].map(AndroidDeviceInfoRepository.batteryStatus),
        [
          BatteryChargingStatus.unknown,
          BatteryChargingStatus.charging,
          BatteryChargingStatus.discharging,
          BatteryChargingStatus.notCharging,
          BatteryChargingStatus.full,
          BatteryChargingStatus.unknown,
        ],
      );
      expect(
        [1, 2, 3, 4, 5, 6, 7].map(AndroidDeviceInfoRepository.batteryHealth),
        [
          BatteryHealth.unknown,
          BatteryHealth.good,
          BatteryHealth.overheat,
          BatteryHealth.dead,
          BatteryHealth.overVoltage,
          BatteryHealth.unspecifiedFailure,
          BatteryHealth.cold,
        ],
      );
      expect(
        [0, 1, 2, 4, 8, 16].map(AndroidDeviceInfoRepository.chargingSource),
        [
          ChargingSource.battery,
          ChargingSource.ac,
          ChargingSource.usb,
          ChargingSource.wireless,
          ChargingSource.dock,
          ChargingSource.unknown,
        ],
      );
    });

    test('unknown level (-1) and missing extras become null', () {
      api.onBattery = () => (
        levelPercent: -1,
        status: 1,
        health: 1,
        plugged: 0,
        technology: '',
        temperatureDeciCelsius: null,
        voltageMillivolts: null,
        isCharging: false,
        cycleCount: null,
      );
      final b = repo.batteryInfo().requireValue;
      expect(b.levelPercent, isNull);
      expect(b.technology, isNull);
      expect(b.temperatureCelsius, isNull);
      expect(b.cycleCount, isNull);
      expect(b.status, BatteryChargingStatus.unknown);
    });

    test('storage separates app volume from device storage', () {
      final s = repo.storageInfo().requireValue;
      expect(s.appAvailableBytes, 25000);
      expect(s.appUsagePercent, 75);
      expect(s.filesystemTotalBytes, 128000000000);
      expect(s.filesystemUsagePercent, 75);
    });

    test('storage without StorageStatsManager figures', () {
      api.onStorage = () => (
        appDataPath: '/data',
        appVolumeTotalBytes: 10,
        appVolumeAvailableBytes: 5,
        appVolumeFreeBytes: 6,
        deviceTotalBytes: null,
        deviceFreeBytes: null,
      );
      expect(repo.storageInfo().requireValue.filesystemUsagePercent, isNull);
    });

    test('system', () {
      final s = repo.systemInfo().requireValue;
      expect(s.kernelVersion, '6.1.75-android14');
      expect(s.runtimeVersion, 'ART 2.1.0');
      expect(s.appBuildNumber, '1');
      expect(s.uptime, const Duration(hours: 1, minutes: 2, seconds: 3));
      expect(s.architecture, 'arm64-v8a');
    });
  });

  group('error handling', () {
    test(
      'a throwing native call becomes a failure result, not an exception',
      () {
        api.onBattery = () => throw StateError('boom');
        final r = repo.batteryInfo();
        expect(r.status, NativeCallStatus.failure);
        expect(r.isSuccess, isFalse);
        expect(r.value, isNull);
        expect(r.error!.message, contains('boom'));
        expect(r.elapsedNanos, greaterThanOrEqualTo(0));
      },
    );

    test('UnsupportedError is classified as unsupported', () {
      api.onStorage = () => throw UnsupportedError('nope');
      expect(repo.storageInfo().error!.code, 'unsupported');
    });

    test('expected-failure inspector operation fails as designed', () {
      final op = repo.operations.firstWhere((o) => o.id == 'buildSerial');
      expect(op.expectedOutcome, ExpectedOutcome.failure);
      final r = op.run() as NativeCallResult<Object?>;
      expect(r.status, NativeCallStatus.failure);
    });
  });

  group('repeated calls and timing', () {
    test('1000 repeated calls are consistent and each is timed', () {
      final first = repo.deviceInfo().requireValue;
      for (var i = 0; i < 1000; i++) {
        final r = repo.deviceInfo();
        expect(r.requireValue, first);
        expect(r.elapsedNanos, greaterThanOrEqualTo(0));
      }
      expect(api.callCount, 1001, reason: 'no hidden caching');
    });

    test('timing covers the native call', () {
      api.onBattery = () {
        final sw = Stopwatch()..start();
        while (sw.elapsedMicroseconds < 2000) {}
        return FakeAndroidNativeApi().onBattery();
      };
      expect(repo.batteryInfo().elapsedNanos, greaterThanOrEqualTo(2000000));
    });

    test('every synchronous inspector operation returns synchronously', () {
      for (final op in repo.operations.where((o) => !o.isAsync)) {
        expect(op.run(), isA<NativeCallResult<Object?>>(), reason: op.id);
      }
    });

    test('background-isolate operation is async and succeeds', () async {
      final op = repo.operations.firstWhere((o) => o.isAsync);
      final r = await op.run();
      expect(r.isSuccess, isTrue);
    });
  });
}
