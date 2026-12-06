import 'enums.dart';
import 'json_model.dart';

class ScreenInfo with JsonModel {
  const ScreenInfo({
    required this.widthPx,
    required this.heightPx,
    required this.scaleFactor,
    required this.densityDpi,
    required this.refreshRateHz,
    required this.supportedRefreshRatesHz,
  });

  /// Physical (native) resolution in pixels.
  final int widthPx;
  final int heightPx;

  /// Logical-to-physical pixel ratio (Android density, iOS scale).
  final double scaleFactor;

  /// Android densityDpi. iOS exposes no DPI API (null).
  final int? densityDpi;

  /// Current (Android) or maximum (iOS) refresh rate.
  final double? refreshRateHz;
  final List<double> supportedRefreshRatesHz;

  @override
  Map<String, Object?> toJson() => {
        'widthPx': widthPx,
        'heightPx': heightPx,
        'scaleFactor': scaleFactor,
        'densityDpi': densityDpi,
        'refreshRateHz': refreshRateHz,
        'supportedRefreshRatesHz': supportedRefreshRatesHz,
      };

  factory ScreenInfo.fromJson(Map<String, Object?> json) => ScreenInfo(
        widthPx: json.integer('widthPx'),
        heightPx: json.integer('heightPx'),
        scaleFactor: json.dbl('scaleFactor'),
        densityDpi: json.intOrNull('densityDpi'),
        refreshRateHz: json.dblOrNull('refreshRateHz'),
        supportedRefreshRatesHz: json.doubles('supportedRefreshRatesHz'),
      );
}

/// Module B: CPU, memory and display.
class HardwareInfo with JsonModel {
  const HardwareInfo({
    required this.cpuArchitecture,
    required this.supportedAbis,
    required this.cpuDescription,
    required this.socManufacturer,
    required this.socModel,
    required this.cpuMaxFrequencyMHz,
    required this.processorCount,
    required this.activeProcessorCount,
    required this.performanceCores,
    required this.efficiencyCores,
    required this.totalMemoryBytes,
    required this.availableMemoryBytes,
    required this.availableMemoryScope,
    required this.isLowMemory,
    required this.thermalState,
    required this.screen,
  });

  final String cpuArchitecture;
  final List<String> supportedAbis;
  final String? cpuDescription;
  final String? socManufacturer;
  final String? socModel;
  final double? cpuMaxFrequencyMHz;
  final int processorCount;
  final int? activeProcessorCount;
  final int? performanceCores;
  final int? efficiencyCores;
  final int totalMemoryBytes;
  final int? availableMemoryBytes;
  final AvailableMemoryScope availableMemoryScope;
  final bool? isLowMemory;
  final ThermalState? thermalState;

  /// Null when no screen is attached yet (e.g. before the first iOS scene).
  final ScreenInfo? screen;

  @override
  Map<String, Object?> toJson() => {
        'cpuArchitecture': cpuArchitecture,
        'supportedAbis': supportedAbis,
        'cpuDescription': cpuDescription,
        'socManufacturer': socManufacturer,
        'socModel': socModel,
        'cpuMaxFrequencyMHz': cpuMaxFrequencyMHz,
        'processorCount': processorCount,
        'activeProcessorCount': activeProcessorCount,
        'performanceCores': performanceCores,
        'efficiencyCores': efficiencyCores,
        'totalMemoryBytes': totalMemoryBytes,
        'availableMemoryBytes': availableMemoryBytes,
        'availableMemoryScope': availableMemoryScope.name,
        'isLowMemory': isLowMemory,
        'thermalState': thermalState?.name,
        'screen': screen?.toJson(),
      };

  factory HardwareInfo.fromJson(Map<String, Object?> json) => HardwareInfo(
        cpuArchitecture: json.str('cpuArchitecture'),
        supportedAbis: json.strings('supportedAbis'),
        cpuDescription: json.strOrNull('cpuDescription'),
        socManufacturer: json.strOrNull('socManufacturer'),
        socModel: json.strOrNull('socModel'),
        cpuMaxFrequencyMHz: json.dblOrNull('cpuMaxFrequencyMHz'),
        processorCount: json.integer('processorCount'),
        activeProcessorCount: json.intOrNull('activeProcessorCount'),
        performanceCores: json.intOrNull('performanceCores'),
        efficiencyCores: json.intOrNull('efficiencyCores'),
        totalMemoryBytes: json.integer('totalMemoryBytes'),
        availableMemoryBytes: json.intOrNull('availableMemoryBytes'),
        availableMemoryScope:
            enumByName(AvailableMemoryScope.values, json['availableMemoryScope']) ??
                AvailableMemoryScope.systemWide,
        isLowMemory: json.boolOrNull('isLowMemory'),
        thermalState: enumByName(ThermalState.values, json['thermalState']),
        screen: json['screen'] == null ? null : ScreenInfo.fromJson(json.obj('screen')),
      );
}
