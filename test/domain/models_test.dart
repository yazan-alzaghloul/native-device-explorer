import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:native_device_explorer/src/domain/models/battery_info.dart';
import 'package:native_device_explorer/src/domain/models/device_info.dart';
import 'package:native_device_explorer/src/domain/models/enums.dart';
import 'package:native_device_explorer/src/domain/models/hardware_info.dart';
import 'package:native_device_explorer/src/domain/models/native_call_result.dart';
import 'package:native_device_explorer/src/domain/models/storage_info.dart';
import 'package:native_device_explorer/src/domain/models/system_info.dart';
import 'package:native_device_explorer/src/native/android/android_device_info_repository.dart';
import 'package:native_device_explorer/src/native/ios/ios_device_info_repository.dart';

import '../support/fakes.dart';

/// Encodes through a JSON string, as persistence or logging would.
T roundTrip<T>(Map<String, Object?> json, T Function(Map<String, Object?>) parse) =>
    parse((jsonDecode(jsonEncode(json)) as Map).cast<String, Object?>());

void main() {
  final android = AndroidDeviceInfoRepository(api: FakeAndroidNativeApi());
  final ios = IOSDeviceInfoRepository(api: FakeIosNativeApi());

  group('JSON round trip', () {
    for (final repo in [android, ios]) {
      final p = repo.platform.label;
      test('$p DeviceInfo', () {
        final v = repo.deviceInfo().requireValue;
        expect(roundTrip(v.toJson(), DeviceInfo.fromJson), v);
      });
      test('$p HardwareInfo (nested ScreenInfo)', () {
        final v = repo.hardwareInfo().requireValue;
        expect(roundTrip(v.toJson(), HardwareInfo.fromJson), v);
      });
      test('$p BatteryInfo', () {
        final v = repo.batteryInfo().requireValue;
        expect(roundTrip(v.toJson(), BatteryInfo.fromJson), v);
      });
      test('$p StorageInfo', () {
        final v = repo.storageInfo().requireValue;
        expect(roundTrip(v.toJson(), StorageInfo.fromJson), v);
      });
      test('$p SystemInfo', () {
        final v = repo.systemInfo().requireValue;
        expect(roundTrip(v.toJson(), SystemInfo.fromJson), v);
      });
    }

    test('NativeCallResult with typed value and error', () {
      final ok = android.batteryInfo();
      final back = roundTrip(
        ok.toJson(),
        (j) => NativeCallResult.fromJson(j, (v) => BatteryInfo.fromJson((v! as Map).cast())),
      );
      expect(back.value, ok.value);
      expect(back.elapsedNanos, ok.elapsedNanos);
      expect(back.technology, InteropTechnology.jnigen);

      final failed = NativeCallResult<int>(
        apiName: 'x',
        platform: NativePlatform.ios,
        technology: InteropTechnology.ffigen,
        status: NativeCallStatus.failure,
        elapsedNanos: 5,
        timestamp: DateTime.utc(2026),
        error: const NativeError(code: 'not_main_thread', message: 'nope'),
      );
      final failedBack = roundTrip(failed.toJson(), (j) => NativeCallResult.fromJson<int>(j, (v) => v! as int));
      expect(failedBack.error, failed.error);
      expect(failedBack.value, isNull);
      expect(() => failedBack.requireValue, throwsStateError);
    });
  });

  group('parsing null and unknown values', () {
    test('nullable fields stay null; unknown enum names fall back', () {
      final battery = BatteryInfo.fromJson({
        'levelPercent': null,
        'status': 'somethingNew',
        'health': null,
        'chargingSource': 'teleport',
      });
      expect(battery.levelPercent, isNull);
      expect(battery.status, BatteryChargingStatus.unknown);
      expect(battery.health, isNull);
      expect(battery.chargingSource, isNull);
    });

    test('malformed required fields fail loudly', () {
      expect(() => DeviceInfo.fromJson({'manufacturer': 42}), throwsA(isA<TypeError>()));
    });

    test('HardwareInfo without screen parses', () {
      final json = ios.hardwareInfo().requireValue.toJson()..['screen'] = null;
      expect(HardwareInfo.fromJson(json).screen, isNull);
    });
  });

  group('StorageInfo derived values', () {
    StorageInfo storage({int total = 100, int avail = 25, int? fsTotal = 200, int? fsFree = 50}) => StorageInfo(
          appStoragePath: '/',
          appTotalBytes: total,
          appAvailableBytes: avail,
          filesystemTotalBytes: fsTotal,
          filesystemFreeBytes: fsFree,
          appAvailableMeaning: '',
          filesystemMeaning: '',
        );

    test('usage percentages', () {
      expect(storage().appUsagePercent, 75);
      expect(storage().filesystemUsagePercent, 75);
    });

    test('degenerate inputs do not divide by zero or go negative', () {
      expect(storage(total: 0, avail: 0).appUsagePercent, 0);
      expect(storage(avail: 150).appUsagePercent, 0);
      expect(storage(fsTotal: null).filesystemUsagePercent, isNull);
    });
  });
}
