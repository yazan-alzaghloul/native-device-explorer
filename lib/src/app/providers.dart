import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../domain/device_info_repository.dart';
import '../domain/models/battery_info.dart';
import '../domain/models/device_info.dart';
import '../domain/models/hardware_info.dart';
import '../domain/models/native_call_result.dart';
import '../domain/models/storage_info.dart';
import '../domain/models/system_info.dart';
import '../native/repository_factory.dart';

/// Overridden in tests with a fake repository.
final deviceInfoRepositoryProvider = Provider<DeviceInfoRepository>(
  (ref) => createPlatformRepository(),
);

// Section providers are synchronous: the native calls behind them return
// immediately, so there is no Future/AsyncValue to unwrap. Refreshing a
// section is `ref.invalidate(provider)`.

final deviceInfoProvider = Provider.autoDispose<NativeCallResult<DeviceInfo>>(
  (ref) => ref.watch(deviceInfoRepositoryProvider).deviceInfo(),
);

final hardwareInfoProvider = Provider.autoDispose<NativeCallResult<HardwareInfo>>(
  (ref) => ref.watch(deviceInfoRepositoryProvider).hardwareInfo(),
);

final batteryInfoProvider = Provider.autoDispose<NativeCallResult<BatteryInfo>>(
  (ref) => ref.watch(deviceInfoRepositoryProvider).batteryInfo(),
);

final storageInfoProvider = Provider.autoDispose<NativeCallResult<StorageInfo>>(
  (ref) => ref.watch(deviceInfoRepositoryProvider).storageInfo(),
);

final systemInfoProvider = Provider.autoDispose<NativeCallResult<SystemInfo>>(
  (ref) => ref.watch(deviceInfoRepositoryProvider).systemInfo(),
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void cycle() => state = switch (state) {
        ThemeMode.system => ThemeMode.light,
        ThemeMode.light => ThemeMode.dark,
        ThemeMode.dark => ThemeMode.system,
      };
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

/// Index of the selected navigation destination.
class SelectedSectionController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final selectedSectionProvider =
    NotifierProvider<SelectedSectionController, int>(SelectedSectionController.new);
