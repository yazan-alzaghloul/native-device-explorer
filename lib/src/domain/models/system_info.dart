import 'enums.dart';
import 'json_model.dart';

/// Module E: OS, runtime and app metadata.
class SystemInfo with JsonModel {
  const SystemInfo({
    required this.platform,
    required this.osName,
    required this.osVersion,
    required this.apiLevel,
    required this.buildId,
    required this.kernelVersion,
    required this.architecture,
    required this.runtimeVersion,
    required this.locale,
    required this.timeZone,
    required this.manufacturer,
    required this.model,
    required this.appIdentifier,
    required this.appVersion,
    required this.appBuildNumber,
    required this.uptime,
  });

  final NativePlatform platform;
  final String osName;
  final String osVersion;
  final int? apiLevel;
  final String? buildId;
  final String? kernelVersion;
  final String architecture;
  final String? runtimeVersion;
  final String locale;
  final String timeZone;
  final String manufacturer;
  final String model;
  final String appIdentifier;
  final String appVersion;
  final String appBuildNumber;
  final Duration uptime;

  @override
  Map<String, Object?> toJson() => {
        'platform': platform.name,
        'osName': osName,
        'osVersion': osVersion,
        'apiLevel': apiLevel,
        'buildId': buildId,
        'kernelVersion': kernelVersion,
        'architecture': architecture,
        'runtimeVersion': runtimeVersion,
        'locale': locale,
        'timeZone': timeZone,
        'manufacturer': manufacturer,
        'model': model,
        'appIdentifier': appIdentifier,
        'appVersion': appVersion,
        'appBuildNumber': appBuildNumber,
        'uptimeMs': uptime.inMilliseconds,
      };

  factory SystemInfo.fromJson(Map<String, Object?> json) => SystemInfo(
        platform: enumByName(NativePlatform.values, json['platform']) ?? NativePlatform.unsupported,
        osName: json.str('osName'),
        osVersion: json.str('osVersion'),
        apiLevel: json.intOrNull('apiLevel'),
        buildId: json.strOrNull('buildId'),
        kernelVersion: json.strOrNull('kernelVersion'),
        architecture: json.str('architecture'),
        runtimeVersion: json.strOrNull('runtimeVersion'),
        locale: json.str('locale'),
        timeZone: json.str('timeZone'),
        manufacturer: json.str('manufacturer'),
        model: json.str('model'),
        appIdentifier: json.str('appIdentifier'),
        appVersion: json.str('appVersion'),
        appBuildNumber: json.str('appBuildNumber'),
        uptime: Duration(milliseconds: json.integer('uptimeMs')),
      );
}
