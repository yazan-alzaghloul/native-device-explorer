import 'enums.dart';
import 'json_model.dart';

/// Module C: battery. Most fields are Android-only; iOS public APIs expose
/// only level, state and Low Power Mode.
class BatteryInfo with JsonModel {
  const BatteryInfo({
    required this.levelPercent,
    required this.status,
    required this.health,
    required this.technology,
    required this.temperatureCelsius,
    required this.voltageMillivolts,
    required this.chargingSource,
    required this.cycleCount,
    required this.isLowPowerMode,
  });

  /// 0–100, or null when the platform reports an unknown level (for example
  /// the iOS simulator).
  final int? levelPercent;
  final BatteryChargingStatus status;
  final BatteryHealth? health;
  final String? technology;
  final double? temperatureCelsius;
  final int? voltageMillivolts;
  final ChargingSource? chargingSource;
  final int? cycleCount;
  final bool? isLowPowerMode;

  @override
  Map<String, Object?> toJson() => {
        'levelPercent': levelPercent,
        'status': status.name,
        'health': health?.name,
        'technology': technology,
        'temperatureCelsius': temperatureCelsius,
        'voltageMillivolts': voltageMillivolts,
        'chargingSource': chargingSource?.name,
        'cycleCount': cycleCount,
        'isLowPowerMode': isLowPowerMode,
      };

  factory BatteryInfo.fromJson(Map<String, Object?> json) => BatteryInfo(
        levelPercent: json.intOrNull('levelPercent'),
        status: enumByName(BatteryChargingStatus.values, json['status']) ??
            BatteryChargingStatus.unknown,
        health: enumByName(BatteryHealth.values, json['health']),
        technology: json.strOrNull('technology'),
        temperatureCelsius: json.dblOrNull('temperatureCelsius'),
        voltageMillivolts: json.intOrNull('voltageMillivolts'),
        chargingSource: enumByName(ChargingSource.values, json['chargingSource']),
        cycleCount: json.intOrNull('cycleCount'),
        isLowPowerMode: json.boolOrNull('isLowPowerMode'),
      );
}
