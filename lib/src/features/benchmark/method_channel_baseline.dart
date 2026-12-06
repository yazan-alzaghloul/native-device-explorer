import 'package:flutter/services.dart';

/// EXPERIMENTAL BASELINE ONLY. The app never reads device data through this
/// channel. It exists so the benchmark can compare the same two operations
/// (`ping`, `batteryLevel`) against a MethodChannel round trip. Handlers live
/// in MainActivity.kt and AppDelegate.swift.
class MethodChannelBaseline {
  const MethodChannelBaseline([this._channel = const MethodChannel('ndx/benchmark_baseline')]);

  final MethodChannel _channel;

  Future<int> ping(int value) async => (await _channel.invokeMethod<int>('ping', value))!;

  Future<num> batteryLevel() async => (await _channel.invokeMethod<num>('batteryLevel'))!;
}
