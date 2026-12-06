import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // EXPERIMENTAL BENCHMARK BASELINE ONLY.
    // The app never reads device data through this channel; all data flows
    // through FFIgen bindings to the Swift bridge in native/ios. These handlers
    // do the same work as ndx_ping / ndx_battery_level so the benchmark
    // compares equivalent operations.
    let channel = FlutterMethodChannel(
      name: "ndx/benchmark_baseline",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "ping":
        result(((call.arguments as? Int) ?? 0) &+ 1)
      case "batteryLevel":
        UIDevice.current.isBatteryMonitoringEnabled = true
        result(UIDevice.current.batteryLevel)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
