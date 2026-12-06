import 'json_model.dart';

/// Module D: storage.
///
/// "App storage" is the volume holding the app's sandbox, as seen by the app:
/// what it can actually write. "Filesystem/device" figures describe the whole
/// volume (iOS) or the device's primary storage (Android StorageStatsManager)
/// and may include space reserved for the system.
class StorageInfo with JsonModel {
  const StorageInfo({
    required this.appStoragePath,
    required this.appTotalBytes,
    required this.appAvailableBytes,
    required this.filesystemTotalBytes,
    required this.filesystemFreeBytes,
    required this.appAvailableMeaning,
    required this.filesystemMeaning,
  });

  final String appStoragePath;
  final int appTotalBytes;
  final int appAvailableBytes;
  final int? filesystemTotalBytes;
  final int? filesystemFreeBytes;

  /// Which native API produced [appAvailableBytes].
  final String appAvailableMeaning;

  /// Which native API produced the filesystem figures.
  final String filesystemMeaning;

  int get appUsedBytes => (appTotalBytes - appAvailableBytes).clamp(0, appTotalBytes);

  /// Share of the app volume that is not available to the app, 0–100.
  double get appUsagePercent =>
      appTotalBytes <= 0 ? 0 : appUsedBytes * 100 / appTotalBytes;

  double? get filesystemUsagePercent {
    final total = filesystemTotalBytes;
    final free = filesystemFreeBytes;
    if (total == null || free == null || total <= 0) return null;
    return (total - free).clamp(0, total) * 100 / total;
  }

  @override
  Map<String, Object?> toJson() => {
        'appStoragePath': appStoragePath,
        'appTotalBytes': appTotalBytes,
        'appAvailableBytes': appAvailableBytes,
        'filesystemTotalBytes': filesystemTotalBytes,
        'filesystemFreeBytes': filesystemFreeBytes,
        'appAvailableMeaning': appAvailableMeaning,
        'filesystemMeaning': filesystemMeaning,
      };

  factory StorageInfo.fromJson(Map<String, Object?> json) => StorageInfo(
        appStoragePath: json.str('appStoragePath'),
        appTotalBytes: json.integer('appTotalBytes'),
        appAvailableBytes: json.integer('appAvailableBytes'),
        filesystemTotalBytes: json.intOrNull('filesystemTotalBytes'),
        filesystemFreeBytes: json.intOrNull('filesystemFreeBytes'),
        appAvailableMeaning: json.str('appAvailableMeaning'),
        filesystemMeaning: json.str('filesystemMeaning'),
      );
}
