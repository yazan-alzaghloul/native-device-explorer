// Runs against the real native layer on a device / emulator / simulator:
//   flutter test integration_test -d <device-id>
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:native_device_explorer/src/domain/device_info_repository.dart';
import 'package:native_device_explorer/src/domain/models/enums.dart';
import 'package:native_device_explorer/src/domain/models/native_call_result.dart';
import 'package:native_device_explorer/src/native/repository_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late DeviceInfoRepository repo;
  setUpAll(() => repo = createPlatformRepository());

  test('uses the expected interop technology', () {
    expect(repo.technology, Platform.isAndroid ? InteropTechnology.jnigen : InteropTechnology.ffigen);
  });

  test('every module call succeeds with plausible values', () {
    final device = repo.deviceInfo();
    final hardware = repo.hardwareInfo();
    final battery = repo.batteryInfo();
    final storage = repo.storageInfo();
    final system = repo.systemInfo();
    for (final r in <NativeCallResult<Object?>>[device, hardware, battery, storage, system]) {
      expect(r.isSuccess, isTrue, reason: '${r.apiName}: ${r.error?.code} ${r.error?.message}');
      expect(r.elapsedNanos, greaterThan(0));
      // ignore: avoid_print
      print('${r.apiName}: ${r.elapsedNanos} ns\n  ${r.rawResponse}');
    }
    expect(device.requireValue.model, isNotEmpty);
    expect(device.requireValue.osVersion, isNotEmpty);
    expect(hardware.requireValue.processorCount, greaterThan(0));
    expect(hardware.requireValue.totalMemoryBytes, greaterThan(512 * 1024 * 1024));
    expect(hardware.requireValue.screen, isNotNull);
    expect(storage.requireValue.appTotalBytes, greaterThan(storage.requireValue.appAvailableBytes));
    expect(system.requireValue.timeZone, isNotEmpty);
    expect(system.requireValue.appVersion, '1.0.0');
    expect(system.requireValue.appBuildNumber, '1');

    if (Platform.isAndroid) {
      expect(device.requireValue.apiLevel, greaterThanOrEqualTo(21));
      expect(battery.requireValue.health, isNotNull);
      expect(system.requireValue.kernelVersion, isNotNull);
    } else {
      expect(device.requireValue.apiLevel, isNull);
      expect(battery.requireValue.health, isNull, reason: 'not exposed by iOS');
    }
  });

  test('inspector operations behave as declared', () async {
    for (final op in repo.operations) {
      final pending = op.run();
      final r = pending is Future<NativeCallResult<Object?>> ? await pending : pending;
      final expectSuccess = op.expectedOutcome == ExpectedOutcome.success;
      expect(r.isSuccess, expectSuccess,
          reason: '${op.id}: ${r.status} ${r.error?.code} ${r.error?.message}');
      if (!expectSuccess) expect(r.error, isNotNull);
      // ignore: avoid_print
      print('${op.id}: ${r.status.name} ${r.error?.code ?? ''} (${r.elapsedNanos} ns)');
    }
  });

  test('10,000 repeated native calls are stable', () {
    final probes = repo.benchmarkProbes;
    for (var i = 0; i < 10000; i++) {
      expect(probes.ping(i), i + 1);
    }
    for (var i = 0; i < 1000; i++) {
      expect(probes.batteryLevelSelfTimedNanos(), greaterThanOrEqualTo(0));
    }
    // Repeated object-returning calls must not leak or change values.
    final first = repo.systemInfo().requireValue.appIdentifier;
    for (var i = 0; i < 1000; i++) {
      expect(repo.systemInfo().requireValue.appIdentifier, first);
    }
  });
}
