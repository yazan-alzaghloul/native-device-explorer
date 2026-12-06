/// Human-readable formatting helpers shared by all screens.
library;

const _binaryUnits = ['B', 'KiB', 'MiB', 'GiB', 'TiB'];
const _decimalUnits = ['B', 'KB', 'MB', 'GB', 'TB'];

/// Binary units (GiB) for RAM; [decimal] units (GB) for storage, matching how
/// device capacity is marketed.
String formatBytes(int? bytes, {bool decimal = false}) {
  if (bytes == null) return '—';
  final base = decimal ? 1000 : 1024;
  final units = decimal ? _decimalUnits : _binaryUnits;
  var value = bytes.toDouble();
  var unit = 0;
  while (value.abs() >= base && unit < units.length - 1) {
    value /= base;
    unit++;
  }
  final digits = unit == 0 ? 0 : (value >= 100 ? 0 : (value >= 10 ? 1 : 2));
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}

String formatNanos(num nanos) {
  if (nanos < 1000) return '${nanos.round()} ns';
  if (nanos < 1e6) return '${(nanos / 1e3).toStringAsFixed(nanos < 1e4 ? 2 : 1)} µs';
  if (nanos < 1e9) return '${(nanos / 1e6).toStringAsFixed(2)} ms';
  return '${(nanos / 1e9).toStringAsFixed(2)} s';
}

String formatPercent(double? value, {int digits = 1}) =>
    value == null ? '—' : '${value.toStringAsFixed(digits)}%';

String formatUptime(Duration d) {
  final days = d.inDays;
  final hours = d.inHours % 24;
  final minutes = d.inMinutes % 60;
  if (days > 0) return '${days}d ${hours}h ${minutes}m';
  if (hours > 0) return '${hours}h ${minutes}m';
  return '${minutes}m ${d.inSeconds % 60}s';
}

String formatHz(double? hz) {
  if (hz == null) return '—';
  return hz == hz.roundToDouble() ? '${hz.round()} Hz' : '${hz.toStringAsFixed(1)} Hz';
}
