import 'package:flutter_test/flutter_test.dart';
import 'package:native_device_explorer/src/domain/models/enums.dart';
import 'package:native_device_explorer/src/features/benchmark/benchmark_controller.dart';
import 'package:native_device_explorer/src/features/benchmark/benchmark_runner.dart';
import 'package:native_device_explorer/src/features/benchmark/benchmark_stats.dart';

void main() {
  group('BenchmarkStats', () {
    test('min / max / mean / median / total', () {
      final s = BenchmarkStats.fromSamples([50, 10, 40, 20, 30]);
      expect(s.count, 5);
      expect(s.minNanos, 10);
      expect(s.maxNanos, 50);
      expect(s.meanNanos, 30);
      expect(s.medianNanos, 30);
      expect(s.totalNanos, 150);
    });

    test('even-length median interpolates; p95', () {
      final s = BenchmarkStats.fromSamples([1, 2, 3, 4]);
      expect(s.medianNanos, 2.5);
      expect(BenchmarkStats.percentile([for (var i = 0; i <= 100; i++) i], 0.95), 95);
    });

    test('single sample and empty input', () {
      expect(BenchmarkStats.fromSamples([7]).medianNanos, 7);
      expect(() => BenchmarkStats.fromSamples([]), throwsArgumentError);
    });
  });

  group('BenchmarkResult overhead separation', () {
    BenchmarkResult result({required List<int> wall, List<int>? native, int harness = 0}) => BenchmarkResult(
          operation: BenchmarkOperation.batteryLevel,
          technology: InteropTechnology.jnigen,
          iterations: wall.length,
          wall: BenchmarkStats.fromSamples(wall),
          native: native == null ? null : BenchmarkStats.fromSamples(native),
          harnessOverheadNanos: harness,
        );

    test('adjusted median and boundary overhead', () {
      final r = result(wall: [1000, 1000, 1000], native: [600, 600, 600], harness: 100);
      expect(r.adjustedMedianNanos, 900);
      expect(r.boundaryOverheadNanos, 300);
    });

    test('never negative', () {
      final r = result(wall: [100], native: [500], harness: 200);
      expect(r.adjustedMedianNanos, 0);
      expect(r.boundaryOverheadNanos, 0);
      expect(result(wall: [100]).boundaryOverheadNanos, isNull);
    });
  });

  group('BenchmarkRunner', () {
    final runner = BenchmarkRunner(chunkSize: 100, warmupIterations: 5, yieldFn: () async {});

    test('measures exactly N calls after warm-up and reports progress', () async {
      var calls = 0;
      final progress = <double>[];
      final samples = await runner.measureSync(1000, (_) => calls++, onProgress: progress.add);
      expect(samples, hasLength(1000));
      expect(calls, 1005);
      expect(samples.every((s) => s >= 0), isTrue);
      expect(progress.last, 1);
    });

    test('collects native self-timing alongside wall time', () async {
      final r = await runner.measureSyncWithNativeTiming(200, () => 42);
      expect(r.wall, hasLength(200));
      expect(r.native, everyElement(42));
    });

    test('async measurement awaits each call', () async {
      var done = 0;
      final samples = await runner.measureAsync(100, (_) async {
        await Future<void>.delayed(Duration.zero);
        done++;
      });
      expect(samples, hasLength(100));
      expect(done, 105);
    });

    test('timing reflects slow calls', () async {
      final samples = await runner.measureSync(10, (_) {
        final sw = Stopwatch()..start();
        while (sw.elapsedMicroseconds < 500) {}
      });
      expect(samples.every((s) => s >= 500000), isTrue);
    });

    test('harness calibration is small and non-negative', () async {
      final overhead = await runner.calibrateOverheadNanos(iterations: 1000);
      expect(overhead, inInclusiveRange(0, 1000000));
    });
  });
}
