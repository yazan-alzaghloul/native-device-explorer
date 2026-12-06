import 'enums.dart';
import 'json_model.dart';

/// Module A: device identity.
class DeviceInfo with JsonModel {
  const DeviceInfo({
    required this.platform,
    required this.manufacturer,
    required this.model,
    required this.modelIdentifier,
    required this.deviceName,
    required this.operatingSystem,
    required this.osVersion,
    required this.apiLevel,
    required this.architecture,
    required this.isPhysicalDevice,
    required this.physicalDeviceDetection,
  });

  final NativePlatform platform;
  final String manufacturer;

  /// Marketing model, e.g. "Pixel 8" or "iPhone".
  final String model;

  /// Hardware identifier, e.g. "shiba" or "iPhone17,1".
  final String? modelIdentifier;

  /// User-assigned name. Android: Settings.Global.DEVICE_NAME. iOS 16+
  /// returns a generic name unless the app holds a special entitlement.
  final String? deviceName;
  final String operatingSystem;
  final String osVersion;

  /// Android API level. iOS has no separate API level (null).
  final int? apiLevel;

  /// Primary CPU ABI / architecture the app process runs as.
  final String architecture;
  final bool isPhysicalDevice;

  /// How [isPhysicalDevice] was determined (a heuristic on Android).
  final String physicalDeviceDetection;

  @override
  Map<String, Object?> toJson() => {
        'platform': platform.name,
        'manufacturer': manufacturer,
        'model': model,
        'modelIdentifier': modelIdentifier,
        'deviceName': deviceName,
        'operatingSystem': operatingSystem,
        'osVersion': osVersion,
        'apiLevel': apiLevel,
        'architecture': architecture,
        'isPhysicalDevice': isPhysicalDevice,
        'physicalDeviceDetection': physicalDeviceDetection,
      };

  factory DeviceInfo.fromJson(Map<String, Object?> json) => DeviceInfo(
        platform: enumByName(NativePlatform.values, json['platform']) ?? NativePlatform.unsupported,
        manufacturer: json.str('manufacturer'),
        model: json.str('model'),
        modelIdentifier: json.strOrNull('modelIdentifier'),
        deviceName: json.strOrNull('deviceName'),
        operatingSystem: json.str('operatingSystem'),
        osVersion: json.str('osVersion'),
        apiLevel: json.intOrNull('apiLevel'),
        architecture: json.str('architecture'),
        isPhysicalDevice: json.boolean('isPhysicalDevice'),
        physicalDeviceDetection: json.str('physicalDeviceDetection'),
      );
}
