import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../domain/models/enums.dart';
import '../../shared/widgets/info_card.dart';
import 'benchmark_controller.dart';

class BenchmarkPage extends ConsumerStatefulWidget {
  const BenchmarkPage({super.key});

  @override
  ConsumerState<BenchmarkPage> createState() => _BenchmarkPageState();
}

class _BenchmarkPageState extends ConsumerState<BenchmarkPage> {
  Set<int> _iterations = {1000};
  Set<BenchmarkOperation> _operations = {...BenchmarkOperation.values};
  Set<BenchmarkMechanism> _mechanisms = {...BenchmarkMechanism.values};

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(benchmarkProvider);
    final controller = ref.read(benchmarkProvider.notifier);
    final technology = ref.watch(deviceInfoRepositoryProvider).technology;
    final canRun = !state.isRunning &&
        technology != InteropTechnology.none &&
        _iterations.isNotEmpty &&
        _operations.isNotEmpty &&
        _mechanisms.isNotEmpty;

    void run({bool fullSuite = false}) => controller.run(
          operations: fullSuite ? BenchmarkOperation.values : _operations.toList(),
          mechanisms: fullSuite ? BenchmarkMechanism.values : _mechanisms.toList(),
          iterations: fullSuite
              ? BenchmarkController.iterationOptions
              : (_iterations.toList()..sort()),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InfoCard(
                  title: 'Configure',
                  icon: Icons.tune,
                  children: [
                    Text('Iterations', style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      multiSelectionEnabled: true,
                      emptySelectionAllowed: true,
                      segments: [
                        for (final n in BenchmarkController.iterationOptions)
                          ButtonSegment(value: n, label: Text(_count(n))),
                      ],
                      selected: _iterations,
                      onSelectionChanged: state.isRunning ? null : (s) => setState(() => _iterations = s),
                    ),
                    const SizedBox(height: 16),
                    Text('Operations', style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final op in BenchmarkOperation.values)
                          FilterChip(
                            label: Text(op.label),
                            tooltip: op.description,
                            selected: _operations.contains(op),
                            onSelected: state.isRunning
                                ? null
                                : (v) => setState(() => _operations = v
                                    ? {..._operations, op}
                                    : ({..._operations}..remove(op))),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Mechanisms', style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in BenchmarkMechanism.values)
                          FilterChip(
                            label: Text(m == BenchmarkMechanism.direct
                                ? '${technology.label} (direct)'
                                : 'MethodChannel (baseline)'),
                            selected: _mechanisms.contains(m),
                            onSelected: state.isRunning
                                ? null
                                : (v) => setState(() => _mechanisms = v
                                    ? {..._mechanisms, m}
                                    : ({..._mechanisms}..remove(m))),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: canRun ? run : null,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Run selected'),
                        ),
                        OutlinedButton.icon(
                          onPressed: canRun ? () => run(fullSuite: true) : null,
                          icon: const Icon(Icons.playlist_play),
                          label: const Text('Full suite (100 / 1k / 10k)'),
                        ),
                        TextButton(
                          onPressed: state.isRunning || state.results.isEmpty ? null : controller.clear,
                          child: const Text('Clear results'),
                        ),
                      ],
                    ),
                    if (state.isRunning) ...[
                      const SizedBox(height: 16),
                      LinearProgressIndicator(value: state.progress),
                      const SizedBox(height: 6),
                      Text(state.currentLabel ?? 'Calibrating…', style: monoStyle(context)),
                    ],
                    if (state.error != null) ...[
                      const SizedBox(height: 12),
                      Text(state.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                const _MethodologyCard(),
                if (state.results.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _ComparisonCard(results: state.results),
                  const SizedBox(height: 16),
                  for (final r in state.results) ...[
                    _ResultCard(result: r),
                    const SizedBox(height: 12),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _count(int n) => n >= 1000 ? '${n ~/ 1000}k' : '$n';
}

class _MethodologyCard extends StatelessWidget {
  const _MethodologyCard();

  @override
  Widget build(BuildContext context) {
    final mode = kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug');
    final theme = Theme.of(context);
    return InfoCard(
      title: 'Methodology',
      icon: Icons.science_outlined,
      children: [
        InfoRow('Build mode', mode),
        InfoRow('Timer', 'Stopwatch, ${Stopwatch().frequency} ticks/s'),
        if (kDebugMode)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              'Debug builds run Dart in JIT mode with asserts; numbers are much slower than '
              'production. Use `flutter run --profile` or `--release` for meaningful results.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            ),
          ),
        Text(
          '• Each sample times exactly one call; 50 warm-up calls run first.\n'
          '• "Harness" is the median time of an empty Dart call measured the same way. It is '
          'subtracted to give the adjusted median.\n'
          '• For direct battery reads, the native side also times its own work and returns it, '
          'so boundary overhead = adjusted median − native median.\n'
          '• MethodChannel samples are awaited round trips (encode → platform thread → '
          'decode). The handlers do the same work as the direct calls.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({required this.results});

  final List<BenchmarkResult> results;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Latest result per (operation, technology, iterations).
    final latest = <String, BenchmarkResult>{};
    for (final r in results) {
      latest.putIfAbsent('${r.operation.name}/${r.technology.name}/${r.iterations}', () => r);
    }
    final rows = latest.values.toList()
      ..sort((a, b) {
        final byOp = a.operation.index.compareTo(b.operation.index);
        if (byOp != 0) return byOp;
        final byN = a.iterations.compareTo(b.iterations);
        return byN != 0 ? byN : a.technology.index.compareTo(b.technology.index);
      });
    final maxMedian = rows.map((r) => r.adjustedMedianNanos).fold<double>(1, math.max);

    return InfoCard(
      title: 'Median latency per call (adjusted)',
      icon: Icons.bar_chart,
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 170,
                  child: Text(
                    '${r.operation.label}\n${r.technology.label} · ${r.iterations}×',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) => Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 18,
                        width: math.max(2, c.maxWidth * r.adjustedMedianNanos / maxMedian),
                        decoration: BoxDecoration(
                          color: r.technology == InteropTechnology.methodChannel
                              ? theme.colorScheme.tertiary
                              : theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 80,
                  child: Text(formatNanos(r.adjustedMedianNanos),
                      textAlign: TextAlign.end, style: monoStyle(context, size: 12)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final BenchmarkResult result;

  @override
  Widget build(BuildContext context) {
    final w = result.wall;
    final native = result.native;
    return InfoCard(
      title: '${result.operation.label} · ${result.technology.label} · ${result.iterations}×',
      icon: result.technology == InteropTechnology.methodChannel ? Icons.forum_outlined : Icons.bolt,
      children: [
        InfoRow('Average', formatNanos(w.meanNanos), mono: true),
        InfoRow('Median', formatNanos(w.medianNanos), mono: true),
        InfoRow('Minimum', formatNanos(w.minNanos), mono: true),
        InfoRow('Maximum', formatNanos(w.maxNanos), mono: true),
        InfoRow('p95', formatNanos(w.p95Nanos), mono: true),
        InfoRow('Total', formatNanos(w.totalNanos), mono: true),
        const Divider(),
        InfoRow('Harness overhead', formatNanos(result.harnessOverheadNanos), mono: true),
        InfoRow('Adjusted median', formatNanos(result.adjustedMedianNanos), mono: true),
        if (native != null) ...[
          InfoRow('Native work (median)', formatNanos(native.medianNanos), mono: true),
          InfoRow('Boundary overhead', formatNanos(result.boundaryOverheadNanos!), mono: true),
        ],
      ],
    );
  }
}
