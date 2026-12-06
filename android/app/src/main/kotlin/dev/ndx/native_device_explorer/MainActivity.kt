package dev.ndx.native_device_explorer

import dev.ndx.native_device_explorer.bridge.DeviceInfoBridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // EXPERIMENTAL BENCHMARK BASELINE ONLY.
        // The app never reads device data through this channel; all data flows
        // through JNIgen bindings. This exists so the benchmark screen can
        // compare the same operations against a MethodChannel round trip.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ndx/benchmark_baseline")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ping" -> result.success(DeviceInfoBridge.ping(call.arguments as Int))
                    "batteryLevel" -> result.success(DeviceInfoBridge.batteryLevel(applicationContext))
                    else -> result.notImplemented()
                }
            }
    }
}
