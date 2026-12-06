package dev.ndx.native_device_explorer.bridge

import android.app.ActivityManager
import android.app.usage.StorageStatsManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.display.DisplayManager
import android.os.BatteryManager
import android.os.Build
import android.os.StatFs
import android.os.SystemClock
import android.os.storage.StorageManager
import android.provider.Settings
import android.view.Display
import java.io.File
import java.util.Locale
import java.util.TimeZone

/**
 * The single entry point Dart calls through JNIgen-generated bindings.
 *
 * Every method is a synchronous `@JvmStatic` call, executed on the calling
 * (Dart) thread. None of the APIs used here require the main looper, a
 * permission, or an asynchronous callback:
 *  - ACTION_BATTERY_CHANGED is a sticky broadcast: registerReceiver(null, …)
 *    returns the last value immediately without registering anything.
 *  - StorageStatsManager.getTotalBytes/getFreeBytes need no permission
 *    (unlike queryStatsForUid). They may block briefly on disk I/O.
 *
 * Failures surface as Java exceptions, which JNIgen rethrows in Dart as
 * `JThrowable`. Values that the platform does not expose are returned as null.
 */
object DeviceInfoBridge {

    // ---------------------------------------------------------------- Modules

    @JvmStatic
    fun device(context: Context): DeviceSnapshot = DeviceSnapshot(
        manufacturer = Build.MANUFACTURER,
        brand = Build.BRAND,
        model = Build.MODEL,
        device = Build.DEVICE,
        product = Build.PRODUCT,
        hardware = Build.HARDWARE,
        deviceName = Settings.Global.getString(context.contentResolver, Settings.Global.DEVICE_NAME),
        osVersion = Build.VERSION.RELEASE,
        sdkInt = Build.VERSION.SDK_INT,
        securityPatch = Build.VERSION.SECURITY_PATCH.ifBlank { null },
        supportedAbis = Build.SUPPORTED_ABIS,
        isEmulator = isProbablyEmulator(),
    )

    @JvmStatic
    fun hardware(context: Context): HardwareSnapshot {
        val activityManager = context.getSystemService(ActivityManager::class.java)
        val memory = ActivityManager.MemoryInfo().also { activityManager.getMemoryInfo(it) }

        val displayManager = context.getSystemService(DisplayManager::class.java)
        val display = displayManager.getDisplay(Display.DEFAULT_DISPLAY)
        val mode = display.mode
        val metrics = context.resources.displayMetrics

        return HardwareSnapshot(
            availableProcessors = Runtime.getRuntime().availableProcessors(),
            socManufacturer = if (Build.VERSION.SDK_INT >= 31) Build.SOC_MANUFACTURER else null,
            socModel = if (Build.VERSION.SDK_INT >= 31) Build.SOC_MODEL else null,
            cpuDescription = readCpuDescription(),
            cpuMaxFrequencyKHz = readLongFile("/sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq"),
            totalMemoryBytes = memory.totalMem,
            availableMemoryBytes = memory.availMem,
            lowMemoryThresholdBytes = memory.threshold,
            isLowMemory = memory.lowMemory,
            screenWidthPx = mode.physicalWidth,
            screenHeightPx = mode.physicalHeight,
            densityDpi = metrics.densityDpi,
            densityScale = metrics.density,
            refreshRateHz = display.refreshRate,
            supportedRefreshRatesHz = display.supportedModes
                .map { it.refreshRate }
                .distinct()
                .sorted()
                .toFloatArray(),
        )
    }

    @JvmStatic
    fun battery(context: Context): BatterySnapshot {
        val manager = context.getSystemService(BatteryManager::class.java)
        val sticky: Intent? = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))

        fun extra(name: String): Int? =
            sticky?.getIntExtra(name, Int.MIN_VALUE)?.takeIf { it != Int.MIN_VALUE }

        val capacity = manager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        val level = if (capacity in 0..100) {
            capacity
        } else {
            val raw = extra(BatteryManager.EXTRA_LEVEL)
            val scale = extra(BatteryManager.EXTRA_SCALE)
            if (raw != null && scale != null && scale > 0) raw * 100 / scale else -1
        }

        return BatterySnapshot(
            levelPercent = level,
            status = extra(BatteryManager.EXTRA_STATUS) ?: BatteryManager.BATTERY_STATUS_UNKNOWN,
            health = extra(BatteryManager.EXTRA_HEALTH) ?: BatteryManager.BATTERY_HEALTH_UNKNOWN,
            plugged = extra(BatteryManager.EXTRA_PLUGGED) ?: 0,
            technology = sticky?.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY)?.ifBlank { null },
            temperatureDeciCelsius = extra(BatteryManager.EXTRA_TEMPERATURE),
            voltageMillivolts = extra(BatteryManager.EXTRA_VOLTAGE),
            isCharging = manager.isCharging,
            cycleCount = if (Build.VERSION.SDK_INT >= 34) extra(BatteryManager.EXTRA_CYCLE_COUNT) else null,
        )
    }

    @JvmStatic
    fun storage(context: Context): StorageSnapshot {
        val dir = context.filesDir
        val stat = StatFs(dir.path)

        var deviceTotal: Long? = null
        var deviceFree: Long? = null
        runCatching {
            val stats = context.getSystemService(StorageStatsManager::class.java)
            deviceTotal = stats.getTotalBytes(StorageManager.UUID_DEFAULT)
            deviceFree = stats.getFreeBytes(StorageManager.UUID_DEFAULT)
        }

        return StorageSnapshot(
            appDataPath = dir.path,
            appVolumeTotalBytes = stat.totalBytes,
            appVolumeAvailableBytes = stat.availableBytes,
            appVolumeFreeBytes = stat.freeBytes,
            deviceTotalBytes = deviceTotal,
            deviceFreeBytes = deviceFree,
        )
    }

    @JvmStatic
    fun system(context: Context): SystemSnapshot {
        val info = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_META_DATA)
        val versionCode = if (Build.VERSION.SDK_INT >= 28) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }
        return SystemSnapshot(
            sdkInt = Build.VERSION.SDK_INT,
            osRelease = Build.VERSION.RELEASE,
            buildId = Build.DISPLAY,
            kernelVersion = System.getProperty("os.version"),
            osArch = System.getProperty("os.arch"),
            runtimeVersion = System.getProperty("java.vm.version"),
            locale = Locale.getDefault().toLanguageTag(),
            timeZone = TimeZone.getDefault().id,
            manufacturer = Build.MANUFACTURER,
            model = Build.MODEL,
            packageName = context.packageName,
            appVersionName = info.versionName,
            appVersionCode = versionCode,
            uptimeMillis = SystemClock.elapsedRealtime(),
        )
    }

    // ---------------------------------------------------------- Benchmarking

    /** Smallest possible call: measures the Dart <-> JNI boundary alone. */
    @JvmStatic
    fun ping(value: Int): Int = value + 1

    /** A real but cheap platform read, used as the "equivalent operation" in benchmarks. */
    @JvmStatic
    fun batteryLevel(context: Context): Int =
        context.getSystemService(BatteryManager::class.java)
            .getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)

    /**
     * Performs the same work as [batteryLevel] but returns how long the native
     * side spent doing it, in nanoseconds. The Dart caller subtracts this from
     * its own wall-clock measurement to estimate pure interop overhead.
     */
    @JvmStatic
    fun batteryLevelSelfTimedNanos(context: Context): Long {
        val start = System.nanoTime()
        batteryLevel(context)
        return System.nanoTime() - start
    }

    // --------------------------------------------------------------- Helpers

    private fun isProbablyEmulator(): Boolean =
        Build.FINGERPRINT.startsWith("generic") ||
            Build.FINGERPRINT.contains("emulator") ||
            Build.HARDWARE.contains("goldfish") ||
            Build.HARDWARE.contains("ranchu") ||
            Build.MODEL.contains("Emulator") ||
            Build.MODEL.contains("Android SDK built for") ||
            Build.PRODUCT.contains("sdk") ||
            Build.PRODUCT.contains("emulator")

    private fun readCpuDescription(): String? = runCatching {
        File("/proc/cpuinfo").useLines { lines ->
            lines.map { it.split(":", limit = 2) }
                .filter { it.size == 2 }
                .firstOrNull { it[0].trim() in setOf("Hardware", "model name", "Processor") }
                ?.get(1)?.trim()
        }
    }.getOrNull()

    private fun readLongFile(path: String): Long? = runCatching {
        File(path).readText().trim().toLong()
    }.getOrNull()
}
