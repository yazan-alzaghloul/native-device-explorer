package dev.ndx.native_device_explorer.bridge

// Immutable value types returned to Dart. JNIgen binds each `val` as a typed
// getter (e.g. `getModel()` -> `model` in Dart). Kotlin nullability is read
// from the class-file Kotlin metadata, so `String?` becomes a nullable JString.
//
// Raw platform constants (battery status, health, plug type) are deliberately
// passed through as Ints; their mapping to Dart enums lives in the Dart layer
// where it can be unit-tested without a device.

class DeviceSnapshot(
    val manufacturer: String,
    val brand: String,
    val model: String,
    val device: String,
    val product: String,
    val hardware: String,
    /** Settings.Global.DEVICE_NAME (API 25+); null when not set. */
    val deviceName: String?,
    val osVersion: String,
    val sdkInt: Int,
    val securityPatch: String?,
    val supportedAbis: Array<String>,
    /** Heuristic based on Build fields; Android has no public API for this. */
    val isEmulator: Boolean,
)

class HardwareSnapshot(
    val availableProcessors: Int,
    /** Build.SOC_MANUFACTURER (API 31+). */
    val socManufacturer: String?,
    /** Build.SOC_MODEL (API 31+). */
    val socModel: String?,
    /** "Hardware" / "model name" line of /proc/cpuinfo, when readable. */
    val cpuDescription: String?,
    /** cpu0 cpuinfo_max_freq in kHz, when readable. */
    val cpuMaxFrequencyKHz: Long?,
    val totalMemoryBytes: Long,
    val availableMemoryBytes: Long,
    val lowMemoryThresholdBytes: Long,
    val isLowMemory: Boolean,
    val screenWidthPx: Int,
    val screenHeightPx: Int,
    val densityDpi: Int,
    val densityScale: Float,
    val refreshRateHz: Float,
    val supportedRefreshRatesHz: FloatArray,
)

class BatterySnapshot(
    /** BatteryManager.BATTERY_PROPERTY_CAPACITY, falling back to level/scale. */
    val levelPercent: Int,
    /** BatteryManager.BATTERY_STATUS_* constant. */
    val status: Int,
    /** BatteryManager.BATTERY_HEALTH_* constant. */
    val health: Int,
    /** BatteryManager.BATTERY_PLUGGED_* bit flags; 0 = on battery. */
    val plugged: Int,
    val technology: String?,
    /** EXTRA_TEMPERATURE, tenths of a degree Celsius. */
    val temperatureDeciCelsius: Int?,
    val voltageMillivolts: Int?,
    val isCharging: Boolean,
    /** EXTRA_CYCLE_COUNT (API 34+). */
    val cycleCount: Int?,
)

class StorageSnapshot(
    /** Path the figures below were measured on (the app's files dir). */
    val appDataPath: String,
    /** StatFs(filesDir): size of the partition holding app data. */
    val appVolumeTotalBytes: Long,
    /** StatFs.availableBytes: what this app may actually write. */
    val appVolumeAvailableBytes: Long,
    /** StatFs.freeBytes: includes blocks reserved for the system. */
    val appVolumeFreeBytes: Long,
    /** StorageStatsManager.getTotalBytes(UUID_DEFAULT) (API 26+): marketed device capacity. */
    val deviceTotalBytes: Long?,
    /** StorageStatsManager.getFreeBytes(UUID_DEFAULT) (API 26+). */
    val deviceFreeBytes: Long?,
)

class SystemSnapshot(
    val sdkInt: Int,
    val osRelease: String,
    val buildId: String,
    /** System property os.version: the Linux kernel release. */
    val kernelVersion: String?,
    /** System property os.arch. */
    val osArch: String?,
    /** Version of the ART runtime (java.vm.version). */
    val runtimeVersion: String?,
    val locale: String,
    val timeZone: String,
    val manufacturer: String,
    val model: String,
    val packageName: String,
    val appVersionName: String?,
    val appVersionCode: Long,
    val uptimeMillis: Long,
)
