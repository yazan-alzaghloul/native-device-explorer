/// Platform the app is running on, as reported by the native layer.
enum NativePlatform {
  android('Android'),
  ios('iOS'),
  unsupported('Unsupported');

  const NativePlatform(this.label);
  final String label;
}

/// Mechanism used to cross from Dart into native code.
enum InteropTechnology {
  jnigen('JNIgen', 'Dart → C (JNI) → JVM, synchronous FFI call'),
  ffigen('FFIgen', 'Dart → C ABI (@Native), synchronous FFI call'),
  methodChannel('MethodChannel', 'Async message over the platform channel (baseline only)'),
  none('None', 'No native interop available');

  const InteropTechnology(this.label, this.description);
  final String label;
  final String description;
}

enum BatteryChargingStatus {
  charging('Charging'),
  discharging('Discharging'),
  notCharging('Not charging'),
  full('Full'),
  unknown('Unknown');

  const BatteryChargingStatus(this.label);
  final String label;
}

enum BatteryHealth {
  good('Good'),
  overheat('Overheat'),
  dead('Dead'),
  overVoltage('Over voltage'),
  unspecifiedFailure('Failure'),
  cold('Cold'),
  unknown('Unknown');

  const BatteryHealth(this.label);
  final String label;
}

enum ChargingSource {
  ac('AC charger'),
  usb('USB'),
  wireless('Wireless'),
  dock('Dock'),
  battery('On battery'),
  unknown('Unknown');

  const ChargingSource(this.label);
  final String label;
}

/// What the "available memory" figure means on this platform.
enum AvailableMemoryScope {
  /// Android: ActivityManager.MemoryInfo.availMem (whole system).
  systemWide('System-wide available RAM'),

  /// iOS: os_proc_available_memory() (this app's headroom before termination).
  appHeadroom('App memory headroom');

  const AvailableMemoryScope(this.label);
  final String label;
}

enum ThermalState {
  nominal('Nominal'),
  fair('Fair'),
  serious('Serious'),
  critical('Critical');

  const ThermalState(this.label);
  final String label;
}

/// Looks up an enum value by [Enum.name]; null for null or unknown input.
T? enumByName<T extends Enum>(List<T> values, Object? name) {
  if (name is! String) return null;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}
