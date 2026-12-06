import '../domain/models/enums.dart';
import '../domain/models/native_call_result.dart';

/// Converts a thrown object into a [NativeError]. Each platform supplies one
/// that recognises its own exception types (JThrowable, IosBridgeException).
typedef ErrorClassifier = NativeError Function(Object error, StackTrace stack);

/// Thrown by a native adapter when a capability is not available.
class NativeUnsupportedException implements Exception {
  const NativeUnsupportedException(this.message);
  final String message;
  @override
  String toString() => 'NativeUnsupportedException: $message';
}

final int _ticksPerSecond = Stopwatch().frequency;

int ticksToNanos(int ticks) => ticks * 1000000000 ~/ _ticksPerSecond;

/// Executes [invoke] (the native crossing) and [convert] (raw → domain model),
/// timing only the native part.
NativeCallResult<T> traceNativeCall<R, T>({
  required String apiName,
  required NativePlatform platform,
  required InteropTechnology technology,
  required R Function() invoke,
  required T Function(R raw) convert,
  required ErrorClassifier classifyError,
  Map<String, Object?> parameters = const {},
}) {
  final call = _TracedCall<R, T>(apiName, platform, technology, parameters, convert, classifyError);
  try {
    return call.succeeded(invoke());
  } catch (e, st) {
    return call.failed(e, st);
  }
}

/// Async variant, only for calls that genuinely cannot complete synchronously
/// (e.g. a native call dispatched to a background isolate). The measured time
/// then includes the async machinery, such as isolate spawn.
Future<NativeCallResult<T>> traceNativeCallAsync<R, T>({
  required String apiName,
  required NativePlatform platform,
  required InteropTechnology technology,
  required Future<R> Function() invoke,
  required T Function(R raw) convert,
  required ErrorClassifier classifyError,
  Map<String, Object?> parameters = const {},
}) async {
  final call = _TracedCall<R, T>(apiName, platform, technology, parameters, convert, classifyError);
  try {
    return call.succeeded(await invoke());
  } catch (e, st) {
    return call.failed(e, st);
  }
}

class _TracedCall<R, T> {
  _TracedCall(
    this.apiName,
    this.platform,
    this.technology,
    this.parameters,
    this.convert,
    this.classifyError,
  ) : timestamp = DateTime.now() {
    _stopwatch.start();
  }

  final String apiName;
  final NativePlatform platform;
  final InteropTechnology technology;
  final Map<String, Object?> parameters;
  final T Function(R raw) convert;
  final ErrorClassifier classifyError;
  final DateTime timestamp;
  final _stopwatch = Stopwatch();

  NativeCallResult<T> succeeded(R raw) {
    _stopwatch.stop();
    try {
      return _result(NativeCallStatus.success, value: convert(raw), raw: raw.toString());
    } catch (e, st) {
      return _result(
        NativeCallStatus.failure,
        error: NativeError(
          code: 'conversion_error',
          message: 'Native call succeeded but its response could not be converted: $e',
          details: st.toString(),
        ),
      );
    }
  }

  NativeCallResult<T> failed(Object error, StackTrace stack) {
    _stopwatch.stop();
    if (error is NativeUnsupportedException) {
      return _result(
        NativeCallStatus.unsupported,
        error: NativeError(code: 'unsupported', message: error.message),
      );
    }
    return _result(NativeCallStatus.failure, error: classifyError(error, stack));
  }

  NativeCallResult<T> _result(NativeCallStatus status, {T? value, String? raw, NativeError? error}) =>
      NativeCallResult<T>(
        apiName: apiName,
        platform: platform,
        technology: technology,
        parameters: parameters,
        status: status,
        value: value,
        rawResponse: raw,
        elapsedNanos: ticksToNanos(_stopwatch.elapsedTicks),
        timestamp: timestamp,
        error: error,
      );
}

/// Fallback classifier for errors that are not platform-specific.
NativeError classifyGenericError(Object error, StackTrace stack) => NativeError(
      code: error is UnsupportedError ? 'unsupported' : 'dart_error',
      message: error.toString(),
      details: stack.toString(),
    );
