import 'enums.dart';
import 'json_model.dart';

enum NativeCallStatus { success, failure, unsupported }

/// A failure reported by, or while talking to, the native side.
class NativeError with JsonModel {
  const NativeError({required this.code, required this.message, this.details});

  /// Stable machine-readable code, e.g. `java_exception`, `not_main_thread`.
  final String code;
  final String message;

  /// Native stack trace or other diagnostic text.
  final String? details;

  @override
  Map<String, Object?> toJson() => {'code': code, 'message': message, 'details': details};

  factory NativeError.fromJson(Map<String, Object?> json) => NativeError(
        code: json.str('code'),
        message: json.str('message'),
        details: json.strOrNull('details'),
      );
}

/// The outcome of one Dart → native call, including the metadata the Interop
/// Inspector displays: which API, how it was reached, what it returned, and
/// how long it took.
class NativeCallResult<T> {
  const NativeCallResult({
    required this.apiName,
    required this.platform,
    required this.technology,
    required this.status,
    required this.elapsedNanos,
    required this.timestamp,
    this.parameters = const {},
    this.value,
    this.rawResponse,
    this.error,
  });

  final String apiName;
  final NativePlatform platform;
  final InteropTechnology technology;
  final Map<String, Object?> parameters;
  final NativeCallStatus status;

  /// The converted, typed value. Non-null exactly when [isSuccess].
  final T? value;

  /// The native response before conversion to the domain model.
  final String? rawResponse;

  /// Wall-clock time of the native call measured on the Dart side.
  final int elapsedNanos;
  final DateTime timestamp;
  final NativeError? error;

  bool get isSuccess => status == NativeCallStatus.success;

  T get requireValue {
    final v = value;
    if (isSuccess && v != null) return v;
    throw StateError('No value: $status ${error?.message ?? ''}');
  }

  Duration get elapsed => Duration(microseconds: elapsedNanos ~/ 1000);

  Map<String, Object?> toJson() => {
        'apiName': apiName,
        'platform': platform.name,
        'technology': technology.name,
        'parameters': parameters,
        'status': status.name,
        'value': switch (value) {
          final JsonModel m => m.toJson(),
          final other => other,
        },
        'rawResponse': rawResponse,
        'elapsedNanos': elapsedNanos,
        'timestamp': timestamp.toUtc().toIso8601String(),
        'error': error?.toJson(),
      };

  /// [parseValue] converts the serialized `value` back to [T].
  static NativeCallResult<T> fromJson<T>(
    Map<String, Object?> json,
    T Function(Object? json) parseValue,
  ) {
    final rawValue = json['value'];
    return NativeCallResult<T>(
      apiName: json.str('apiName'),
      platform: enumByName(NativePlatform.values, json['platform']) ?? NativePlatform.unsupported,
      technology: enumByName(InteropTechnology.values, json['technology']) ?? InteropTechnology.none,
      parameters: (json['parameters'] as Map?)?.cast<String, Object?>() ?? const {},
      status: enumByName(NativeCallStatus.values, json['status']) ?? NativeCallStatus.failure,
      value: rawValue == null ? null : parseValue(rawValue),
      rawResponse: json.strOrNull('rawResponse'),
      elapsedNanos: json.integer('elapsedNanos'),
      timestamp: DateTime.parse(json.str('timestamp')),
      error: json['error'] == null ? null : NativeError.fromJson(json.obj('error')),
    );
  }
}
