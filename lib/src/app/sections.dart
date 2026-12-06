import 'package:material_ui/material_ui.dart';

/// Navigation destinations, in display order.
enum Section {
  overview('Overview', Icons.dashboard_outlined, Icons.dashboard),
  hardware('Hardware', Icons.memory_outlined, Icons.memory),
  battery('Battery', Icons.battery_std_outlined, Icons.battery_full),
  storage('Storage', Icons.storage_outlined, Icons.storage),
  system('System', Icons.info_outline, Icons.info),
  inspector('Interop Inspector', Icons.troubleshoot_outlined, Icons.troubleshoot, navLabel: 'Inspector'),
  benchmark('Benchmark', Icons.speed_outlined, Icons.speed);

  const Section(this.label, this.icon, this.selectedIcon, {this._navLabel});
  final String label;
  final String? _navLabel;

  /// Shorter label for navigation destinations; [label] is used as the title.
  String get navLabel => _navLabel ?? label;
  final IconData icon;
  final IconData selectedIcon;
}
