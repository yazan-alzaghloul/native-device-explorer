import '../domain/device_info_repository.dart';
import '../domain/models/enums.dart';
import '../domain/models/native_call_result.dart';

/// Used on hosts without a native implementation (desktop, web, tests).
/// Every call reports `unsupported` explicitly; there is no hidden fallback.
class UnsupportedDeviceInfoRepository implements DeviceInfoRepository {
  @override
  NativePlatform get platform => NativePlatform.unsupported;

  @override
  InteropTechnology get technology => InteropTechnology.none;

  NativeCallResult<T> _unsupported<T>(String api) => NativeCallResult<T>(
        apiName: api,
        platform: platform,
        technology: technology,
        status: NativeCallStatus.unsupported,
        elapsedNanos: 0,
        timestamp: DateTime.now(),
        error: const NativeError(
          code: 'unsupported_platform',
          message: 'Native Device Explorer implements Android (JNIgen) and iOS (FFIgen) only.',
        ),
      );

  @override
  NativeCallResult<Never> deviceInfo() => _unsupported('deviceInfo');
  @override
  NativeCallResult<Never> hardwareInfo() => _unsupported('hardwareInfo');
  @override
  NativeCallResult<Never> batteryInfo() => _unsupported('batteryInfo');
  @override
  NativeCallResult<Never> storageInfo() => _unsupported('storageInfo');
  @override
  NativeCallResult<Never> systemInfo() => _unsupported('systemInfo');

  @override
  List<NativeOperation> get operations => const [];

  @override
  BenchmarkProbes get benchmarkProbes => BenchmarkProbes(
        ping: (_) => throw UnsupportedError('No native platform'),
        batteryLevel: () => throw UnsupportedError('No native platform'),
        batteryLevelSelfTimedNanos: () => throw UnsupportedError('No native platform'),
      );
}
