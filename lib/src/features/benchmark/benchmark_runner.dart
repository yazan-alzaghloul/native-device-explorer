import 'dart:async';

import '../../native/native_call.dart' show ticksToNanos;

/// Measures per-call latency of synchronous and asynchronous native calls.
///
/// Each sample is the Stopwatch delta around exactly one call. The runner
/// yields to the event loop between chunks so 10,000 iterations don't freeze
/// the UI; yields fall outside the measured intervals.
class BenchmarkRunner {
  BenchmarkRunner({this.chunkSize = 250, this.warmupIterations = 50, Future<void> Function()? yieldFn})
      : _yield = yieldFn ?? _defaultYield;

  final int chunkSize;
  final int warmupIterations;
  final Future<void> Function() _yield;

  static Future<void> _defaultYield() => Future<void>.delayed(Duration.zero);

  /// Times [call] [iterations] times. Returns one sample (ns) per call.
  Future<List<int>> measureSync(
    int iterations,
    void Function(int i) call, {
    void Function(double progress)? onProgress,
  }) async {
    for (var i = 0; i < warmupIterations; i++) {
      call(i);
    }
    final samples = List<int>.filled(iterations, 0);
    final sw = Stopwatch()..start();
    for (var i = 0; i < iterations; i++) {
      final t0 = sw.elapsedTicks;
      call(i);
      samples[i] = ticksToNanos(sw.elapsedTicks - t0);
      if ((i + 1) % chunkSize == 0) {
        onProgress?.call((i + 1) / iterations);
        await _yield();
      }
    }
    onProgress?.call(1);
    return samples;
  }

  /// Like [measureSync], but [call] returns the native side's own duration
  /// (ns) for the same call, collected alongside the Dart wall-clock sample.
  Future<({List<int> wall, List<int> native})> measureSyncWithNativeTiming(
    int iterations,
    int Function() call, {
    void Function(double progress)? onProgress,
  }) async {
    for (var i = 0; i < warmupIterations; i++) {
      call();
    }
    final wall = List<int>.filled(iterations, 0);
    final native = List<int>.filled(iterations, 0);
    final sw = Stopwatch()..start();
    for (var i = 0; i < iterations; i++) {
      final t0 = sw.elapsedTicks;
      native[i] = call();
      wall[i] = ticksToNanos(sw.elapsedTicks - t0);
      if ((i + 1) % chunkSize == 0) {
        onProgress?.call((i + 1) / iterations);
        await _yield();
      }
    }
    onProgress?.call(1);
    return (wall: wall, native: native);
  }

  /// Times awaited asynchronous calls (MethodChannel round trips).
  Future<List<int>> measureAsync(
    int iterations,
    Future<void> Function(int i) call, {
    void Function(double progress)? onProgress,
  }) async {
    for (var i = 0; i < warmupIterations; i++) {
      await call(i);
    }
    final samples = List<int>.filled(iterations, 0);
    final sw = Stopwatch()..start();
    for (var i = 0; i < iterations; i++) {
      final t0 = sw.elapsedTicks;
      await call(i);
      samples[i] = ticksToNanos(sw.elapsedTicks - t0);
      if ((i + 1) % chunkSize == 0) onProgress?.call((i + 1) / iterations);
    }
    onProgress?.call(1);
    return samples;
  }

  /// Median cost of the measurement harness itself (an empty call), which is
  /// subtracted from results to isolate the native call.
  Future<int> calibrateOverheadNanos({int iterations = 5000}) async {
    var sink = 0;
    final samples = await measureSync(iterations, (i) => sink ^= i);
    if (sink == -1) samples.add(0); // keep `sink` observable
    samples.sort();
    return samples[samples.length ~/ 2];
  }
}
