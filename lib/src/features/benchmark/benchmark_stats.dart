/// Summary statistics over per-call samples, in nanoseconds.
class BenchmarkStats {
  const BenchmarkStats({
    required this.count,
    required this.totalNanos,
    required this.minNanos,
    required this.maxNanos,
    required this.meanNanos,
    required this.medianNanos,
    required this.p95Nanos,
  });

  factory BenchmarkStats.fromSamples(List<int> samples) {
    if (samples.isEmpty) throw ArgumentError.value(samples, 'samples', 'must not be empty');
    final sorted = [...samples]..sort();
    final total = sorted.fold<int>(0, (a, b) => a + b);
    return BenchmarkStats(
      count: sorted.length,
      totalNanos: total,
      minNanos: sorted.first,
      maxNanos: sorted.last,
      meanNanos: total / sorted.length,
      medianNanos: percentile(sorted, 0.5),
      p95Nanos: percentile(sorted, 0.95),
    );
  }

  final int count;
  final int totalNanos;
  final int minNanos;
  final int maxNanos;
  final double meanNanos;
  final double medianNanos;
  final double p95Nanos;

  /// Linear-interpolated percentile of an already sorted list.
  static double percentile(List<int> sorted, double p) {
    if (sorted.length == 1) return sorted.first.toDouble();
    final rank = p * (sorted.length - 1);
    final lower = rank.floor();
    final upper = rank.ceil();
    final weight = rank - lower;
    return sorted[lower] * (1 - weight) + sorted[upper] * weight;
  }
}
