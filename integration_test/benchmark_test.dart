// Headless version of the Benchmark screen, for reproducible numbers.
// Profile mode (AOT) gives representative results; it needs a physical
// device or an Android emulator (the iOS simulator supports debug only):
//   flutter drive --profile --driver=test_driver/integration_test.dart \
//     --target=integration_test/benchmark_test.dart -d <device-id>
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:native_device_explorer/src/core/format.dart';
import 'package:native_device_explorer/src/features/benchmark/benchmark_controller.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('benchmark suite', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final sub = container.listen(benchmarkProvider, (_, _) {});
    addTearDown(sub.close);

    await tester.runAsync(() => container.read(benchmarkProvider.notifier).run(
          operations: BenchmarkOperation.values,
          mechanisms: BenchmarkMechanism.values,
          iterations: BenchmarkController.iterationOptions,
        ));

    final state = container.read(benchmarkProvider);
    expect(state.error, isNull);
    expect(state.results, hasLength(12));

    final mode = kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug');
    final rows = state.results.reversed.map((r) {
      String f(num n) => formatNanos(n).padLeft(10);
      return '${r.operation.label.padRight(15)} ${r.technology.label.padRight(13)} '
          '${r.iterations.toString().padLeft(6)} |'
          '${f(r.wall.meanNanos)}${f(r.wall.medianNanos)}${f(r.wall.minNanos)}'
          '${f(r.wall.maxNanos)}${f(r.wall.totalNanos)}${f(r.adjustedMedianNanos)}'
          '${r.native == null ? '         -' : f(r.native!.medianNanos)}'
          '${r.boundaryOverheadNanos == null ? '         -' : f(r.boundaryOverheadNanos!)}';
    });
    // ignore: avoid_print
    print('BENCHMARK ($mode, harness ${formatNanos(state.results.first.harnessOverheadNanos)})\n'
        '${'operation'.padRight(15)} ${'mechanism'.padRight(13)} ${'calls'.padLeft(6)} |'
        '       avg    median       min       max     total  adj.med  native  boundary\n'
        '${rows.join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
