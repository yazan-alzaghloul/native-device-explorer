import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/enums.dart';
import 'benchmark_runner.dart';
import 'benchmark_stats.dart';
import 'method_channel_baseline.dart';

enum BenchmarkOperation {
  ping('ping(value)', 'Returns value + 1: boundary cost only'),
  batteryLevel('batteryLevel()', 'Reads the battery level through the platform API');

  const BenchmarkOperation(this.label, this.description);
  final String label;
  final String description;
}

enum BenchmarkMechanism { direct, methodChannel }

class BenchmarkResult {
  const BenchmarkResult({
    required this.operation,
    required this.technology,
    required this.iterations,
    required this.wall,
    required this.harnessOverheadNanos,
    this.native,
  });

  final BenchmarkOperation operation;
  final InteropTechnology technology;
  final int iterations;

  /// Dart-side wall clock per call.
  final BenchmarkStats wall;

  /// Native-side self-reported duration per call (direct battery reads only).
  final BenchmarkStats? native;

  /// Median cost of timing an empty Dart call.
  final int harnessOverheadNanos;

  /// Median wall time with the measurement harness cost removed.
  double get adjustedMedianNanos => math.max(0, wall.medianNanos - harnessOverheadNanos);

  /// Estimated cost of crossing the boundary: adjusted wall time minus the
  /// time the native side spent doing the actual work.
  double? get boundaryOverheadNanos =>
      native == null ? null : math.max(0, adjustedMedianNanos - native!.medianNanos);
}

class BenchmarkState {
  const BenchmarkState({
    this.isRunning = false,
    this.progress = 0,
    this.currentLabel,
    this.results = const [],
    this.error,
  });

  final bool isRunning;
  final double progress;
  final String? currentLabel;
  final List<BenchmarkResult> results;
  final String? error;

  BenchmarkState copyWith({
    bool? isRunning,
    double? progress,
    String? currentLabel,
    List<BenchmarkResult>? results,
    String? error,
    bool clearError = false,
  }) =>
      BenchmarkState(
        isRunning: isRunning ?? this.isRunning,
        progress: progress ?? this.progress,
        currentLabel: currentLabel ?? this.currentLabel,
        results: results ?? this.results,
        error: clearError ? null : error ?? this.error,
      );
}

final benchmarkRunnerProvider = Provider<BenchmarkRunner>((ref) => BenchmarkRunner());
final methodChannelBaselineProvider = Provider<MethodChannelBaseline>(
  (ref) => const MethodChannelBaseline(),
);

class BenchmarkController extends Notifier<BenchmarkState> {
  static const iterationOptions = [100, 1000, 10000];

  @override
  BenchmarkState build() => const BenchmarkState();

  Future<void> run({
    required List<BenchmarkOperation> operations,
    required List<BenchmarkMechanism> mechanisms,
    required List<int> iterations,
  }) async {
    if (state.isRunning) return;
    final repository = ref.read(deviceInfoRepositoryProvider);
    final runner = ref.read(benchmarkRunnerProvider);
    final channel = ref.read(methodChannelBaselineProvider);
    final probes = repository.benchmarkProbes;

    final plan = [
      for (final n in iterations)
        for (final op in operations)
          for (final m in mechanisms) (op: op, mechanism: m, iterations: n),
    ];
    state = state.copyWith(isRunning: true, progress: 0, clearError: true);

    try {
      final overhead = await runner.calibrateOverheadNanos();
      final results = <BenchmarkResult>[];
      for (final (index, step) in plan.indexed) {
        if (!ref.mounted) return;
        final technology = step.mechanism == BenchmarkMechanism.direct
            ? repository.technology
            : InteropTechnology.methodChannel;
        state = state.copyWith(
          currentLabel: '${step.op.label} · ${technology.label} · ${step.iterations}×',
        );
        void progress(double p) {
          if (ref.mounted) state = state.copyWith(progress: (index + p) / plan.length);
        }

        final BenchmarkStats wall;
        BenchmarkStats? native;
        switch ((step.op, step.mechanism)) {
          case (BenchmarkOperation.ping, BenchmarkMechanism.direct):
            wall = BenchmarkStats.fromSamples(
              await runner.measureSync(step.iterations, probes.ping, onProgress: progress),
            );
          case (BenchmarkOperation.batteryLevel, BenchmarkMechanism.direct):
            final samples = await runner.measureSyncWithNativeTiming(
              step.iterations,
              probes.batteryLevelSelfTimedNanos,
              onProgress: progress,
            );
            wall = BenchmarkStats.fromSamples(samples.wall);
            native = BenchmarkStats.fromSamples(samples.native);
          case (BenchmarkOperation.ping, BenchmarkMechanism.methodChannel):
            wall = BenchmarkStats.fromSamples(
              await runner.measureAsync(step.iterations, channel.ping, onProgress: progress),
            );
          case (BenchmarkOperation.batteryLevel, BenchmarkMechanism.methodChannel):
            wall = BenchmarkStats.fromSamples(
              await runner.measureAsync(step.iterations, (_) => channel.batteryLevel(),
                  onProgress: progress),
            );
        }
        results.add(BenchmarkResult(
          operation: step.op,
          technology: technology,
          iterations: step.iterations,
          wall: wall,
          native: native,
          harnessOverheadNanos: overhead,
        ));
      }
      if (!ref.mounted) return;
      state = BenchmarkState(results: [...results, ...state.results], progress: 1);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isRunning: false, error: e.toString());
    }
  }

  void clear() => state = const BenchmarkState();
}

final benchmarkProvider =
    NotifierProvider<BenchmarkController, BenchmarkState>(BenchmarkController.new);
