// C ABI contract between Dart (via FFIgen) and the Swift implementation in
// native/ios/Sources (exported with @_cdecl).
//
// Design rules:
//  * Plain C only: FFIgen parses this header; Swift imports it with
//    -import-objc-header so both sides share one definition of each struct.
//  * The caller owns all memory. Dart allocates the struct, Swift fills it.
//    Strings are fixed-size, NUL-terminated UTF-8 buffers, truncated on a
//    character boundary. Nothing is malloc'd across the boundary, so nothing
//    needs freeing.
//  * Every "get" function returns an NdxStatus. On failure,
//    ndx_copy_last_error() describes what went wrong.
//  * Numeric fields that the platform does not expose are set to -1.

#ifndef NDX_BRIDGE_H
#define NDX_BRIDGE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
  NDX_OK = 0,
  NDX_ERROR_NULL_ARGUMENT = 1,
  /// UIKit APIs (UIDevice, UIScreen) are main-thread only. Dart's root isolate
  /// runs on the iOS main thread (merged platform/UI threads), so this only
  /// happens when called from a background isolate.
  NDX_ERROR_NOT_MAIN_THREAD = 2,
  NDX_ERROR_INTERNAL = 3,
};

// UIDevice.BatteryState raw values.
enum {
  NDX_BATTERY_STATE_UNKNOWN = 0,
  NDX_BATTERY_STATE_UNPLUGGED = 1,
  NDX_BATTERY_STATE_CHARGING = 2,
  NDX_BATTERY_STATE_FULL = 3,
};

typedef struct NdxDeviceInfo {
  char model[64];           // UIDevice.model, e.g. "iPhone"
  char localizedModel[64];  // UIDevice.localizedModel
  char name[128];           // UIDevice.name (generic since iOS 16 without entitlement)
  char systemName[32];      // UIDevice.systemName, e.g. "iOS"
  char systemVersion[32];   // UIDevice.systemVersion
  char machine[64];         // uname().machine, e.g. "iPhone17,1" ("arm64" on simulator)
  char simulatorModelIdentifier[64];  // SIMULATOR_MODEL_IDENTIFIER, simulator only
  int32_t userInterfaceIdiom;         // UIUserInterfaceIdiom raw value
  bool isSimulator;                   // compile-time targetEnvironment(simulator)
} NdxDeviceInfo;

typedef struct NdxHardwareInfo {
  char cpuArchitecture[32];  // compile-time arch: "arm64" / "x86_64"
  char cpuBrand[128];        // sysctl machdep.cpu.brand_string (empty if unavailable)
  int32_t processorCount;        // ProcessInfo.processorCount
  int32_t activeProcessorCount;  // ProcessInfo.activeProcessorCount
  int32_t performanceCores;      // sysctl hw.perflevel0.physicalcpu, -1 if unavailable
  int32_t efficiencyCores;       // sysctl hw.perflevel1.physicalcpu, -1 if unavailable
  int64_t physicalMemoryBytes;   // ProcessInfo.physicalMemory
  int64_t appAvailableMemoryBytes;  // os_proc_available_memory(), -1 if unavailable
  int32_t thermalState;             // ProcessInfo.ThermalState raw value
  double screenWidthPoints;
  double screenHeightPoints;
  double screenScale;        // UIScreen.scale
  double screenNativeScale;  // UIScreen.nativeScale
  int32_t screenNativeWidthPx;   // UIScreen.nativeBounds
  int32_t screenNativeHeightPx;
  int32_t maximumFramesPerSecond;  // UIScreen.maximumFramesPerSecond, -1 if no screen
} NdxHardwareInfo;

typedef struct NdxBatteryInfo {
  float level;    // UIDevice.batteryLevel: 0.0–1.0, or -1 when unknown (always on simulator)
  int32_t state;  // NDX_BATTERY_STATE_*
  bool isLowPowerModeEnabled;  // ProcessInfo.isLowPowerModeEnabled
} NdxBatteryInfo;

typedef struct NdxStorageInfo {
  char homePath[512];  // NSHomeDirectory(): the app's sandbox container
  int64_t volumeTotalBytes;                   // volumeTotalCapacity
  int64_t volumeAvailableBytes;               // volumeAvailableCapacity
  int64_t volumeAvailableForImportantBytes;   // ...ForImportantUsage, -1 if unavailable
  int64_t volumeAvailableForOpportunisticBytes;  // ...ForOpportunisticUsage, -1 if unavailable
  int64_t fileSystemSizeBytes;  // FileManager.attributesOfFileSystem .systemSize
  int64_t fileSystemFreeBytes;  // .systemFreeSize
} NdxStorageInfo;

typedef struct NdxSystemInfo {
  char systemName[32];
  char systemVersion[32];
  char osVersionString[128];  // ProcessInfo.operatingSystemVersionString
  char kernelRelease[64];     // uname().release (Darwin version)
  char kernelVersion[256];    // uname().version
  char machine[64];           // uname().machine
  char locale[64];            // Locale.current.identifier
  char timeZone[64];          // TimeZone.current.identifier
  char bundleIdentifier[128];
  char appVersion[64];        // CFBundleShortVersionString
  char appBuild[64];          // CFBundleVersion
  int32_t osMajor;
  int32_t osMinor;
  int32_t osPatch;
  double systemUptimeSeconds;  // ProcessInfo.systemUptime
} NdxSystemInfo;

int32_t ndx_get_device_info(NdxDeviceInfo *out);
int32_t ndx_get_hardware_info(NdxHardwareInfo *out);
int32_t ndx_get_battery_info(NdxBatteryInfo *out);
int32_t ndx_get_storage_info(NdxStorageInfo *out);
int32_t ndx_get_system_info(NdxSystemInfo *out);

/// Copies the last error message of the calling thread. Returns its length.
int32_t ndx_copy_last_error(char *buffer, int32_t capacity);

// ---- Benchmark helpers --------------------------------------------------

/// Smallest possible call: measures the Dart <-> C boundary alone.
int32_t ndx_ping(int32_t value);

/// UIDevice.batteryLevel. The "equivalent operation" used in benchmarks.
float ndx_battery_level(void);

/// Same work as ndx_battery_level, but returns the native-side duration in
/// nanoseconds, so Dart can subtract it from its own wall-clock measurement.
int64_t ndx_battery_level_self_timed_ns(void);

#ifdef __cplusplus
}
#endif

#endif  // NDX_BRIDGE_H
