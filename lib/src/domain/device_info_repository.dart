import 'dart:async';

import 'models/battery_info.dart';
import 'models/device_info.dart';
import 'models/enums.dart';
import 'models/hardware_info.dart';
import 'models/native_call_result.dart';
import 'models/storage_info.dart';
import 'models/system_info.dart';

/// The single abstraction the presentation layer depends on. Implementations
/// (AndroidDeviceInfoRepository / IOSDeviceInfoRepository) hide which native
/// technology answers each call.
///
/// All module reads are synchronous: both JNIgen and FFIgen calls run on the
/// calling thread and return immediately, so no Future is involved.
abstract interface class DeviceInfoRepository {
  NativePlatform get platform;
  InteropTechnology get technology;

  NativeCallResult<DeviceInfo> deviceInfo();
  NativeCallResult<HardwareInfo> hardwareInfo();
  NativeCallResult<BatteryInfo> batteryInfo();
  NativeCallResult<StorageInfo> storageInfo();
  NativeCallResult<SystemInfo> systemInfo();

  /// Every native call the Interop Inspector can execute individually.
  List<NativeOperation> get operations;

  /// Native entry points used by the benchmark screen.
  BenchmarkProbes get benchmarkProbes;
}

enum ExpectedOutcome { success, failure }

/// One inspectable native call.
class NativeOperation {
  const NativeOperation({
    required this.id,
    required this.apiName,
    required this.description,
    required this.run,
    this.parameters = const {},
    this.expectedOutcome = ExpectedOutcome.success,
    this.isAsync = false,
  });

  final String id;
  final String apiName;
  final String description;
  final Map<String, Object?> parameters;

  /// Operations that demonstrate a platform restriction are expected to fail.
  final ExpectedOutcome expectedOutcome;

  /// True only for operations that genuinely need to be async (for example,
  /// calls made from a background isolate). Everything else is synchronous.
  final bool isAsync;
  final FutureOr<NativeCallResult<Object?>> Function() run;
}

/// Minimal native entry points with equivalent semantics on both platforms.
class BenchmarkProbes {
  const BenchmarkProbes({
    required this.ping,
    required this.batteryLevel,
    required this.batteryLevelSelfTimedNanos,
  });

  /// Returns value + 1. Measures the language boundary alone.
  final int Function(int value) ping;

  /// Reads the battery level through the platform API.
  final num Function() batteryLevel;

  /// Same work as [batteryLevel]; returns native-side duration in ns.
  final int Function() batteryLevelSelfTimedNanos;
}
