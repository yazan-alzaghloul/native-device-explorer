import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../domain/device_info_repository.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/native_call_result.dart';
import 'inspector_controller.dart';

class InspectorPage extends ConsumerWidget {
  const InspectorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(deviceInfoRepositoryProvider);
    final state = ref.watch(inspectorProvider);
    final controller = ref.read(inspectorProvider.notifier);
    final operations = repo.operations;
    final busy = state.running.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FlowCard(
                  platform: repo.platform,
                  technology: repo.technology,
                  actions: [
                    FilledButton.icon(
                      onPressed: busy || operations.isEmpty ? null : controller.runAll,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Run all'),
                    ),
                    OutlinedButton.icon(
                      onPressed: busy || state.results.isEmpty ? null : controller.clear,
                      icon: const Icon(Icons.clear_all),
                      label: const Text('Clear'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (operations.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No native operations on this platform.'),
                    ),
                  ),
                for (final op in operations) ...[
                  _OperationCard(
                    operation: op,
                    platform: repo.platform,
                    technology: repo.technology,
                    result: state.results[op.id],
                    isRunning: state.running.contains(op.id),
                    onRun: () => controller.run(op),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FlowCard extends StatelessWidget {
  const _FlowCard({required this.platform, required this.technology, required this.actions});

  final NativePlatform platform;
  final InteropTechnology technology;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final steps = switch (technology) {
      InteropTechnology.jnigen => const [
          'Dart UI',
          'Repository',
          'JNIgen binding',
          'JNI (C)',
          'Kotlin facade',
          'Android API',
        ],
      InteropTechnology.ffigen => const [
          'Dart UI',
          'Repository',
          'FFIgen @Native',
          'C ABI',
          'Swift @_cdecl',
          'UIKit / Foundation',
        ],
      _ => const ['Dart UI', 'Repository', 'Unsupported'],
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Native Interoperability Inspector', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${platform.label} · ${technology.label}: ${technology.description}. '
              'Each call below runs on demand and is timed on the Dart side.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 8,
              children: [
                for (final (i, step) in steps.indexed) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: i >= 2 && i <= 3
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(step, style: monoStyle(context, size: 12)),
                  ),
                  if (i < steps.length - 1)
                    Icon(Icons.arrow_forward, size: 16, color: theme.colorScheme.onSurfaceVariant),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ),
      ),
    );
  }
}

class _OperationCard extends StatelessWidget {
  const _OperationCard({
    required this.operation,
    required this.platform,
    required this.technology,
    required this.result,
    required this.isRunning,
    required this.onRun,
  });

  final NativeOperation operation;
  final NativePlatform platform;
  final InteropTechnology technology;
  final NativeCallResult<Object?>? result;
  final bool isRunning;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = result;
    final expectedFailure = operation.expectedOutcome == ExpectedOutcome.failure;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: _StatusIcon(result: r, expectedFailure: expectedFailure),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(operation.apiName,
                          style: monoStyle(context, size: 13).copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(operation.description, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Tag(platform.label),
                          _Tag(technology.label, highlight: true),
                          _Tag(operation.isAsync ? 'async' : 'sync'),
                          if (expectedFailure) const _Tag('expected failure', warning: true),
                          if (r != null) _Tag(formatNanos(r.elapsedNanos), mono: true),
                        ],
                      ),
                    ],
                  ),
                ),
                isRunning
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3)),
                      )
                    : IconButton(
                        tooltip: 'Execute native call',
                        onPressed: onRun,
                        icon: Icon(r == null ? Icons.play_arrow : Icons.refresh),
                      ),
              ],
            ),
            if (r != null) _ResultDetails(operation: operation, result: r),
          ],
        ),
      ),
    );
  }
}

class _ResultDetails extends StatelessWidget {
  const _ResultDetails({required this.operation, required this.result});

  final NativeOperation operation;
  final NativeCallResult<Object?> result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = result.error;
    final time = TimeOfDay.fromDateTime(result.timestamp).format(context);
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.only(left: 36, right: 8),
        childrenPadding: const EdgeInsets.only(left: 36, right: 16, bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: Text(
          '${result.status.name.toUpperCase()} · ${formatNanos(result.elapsedNanos)} · $time',
          style: theme.textTheme.labelLarge,
        ),
        children: [
          _Field('API', result.apiName),
          _Field('Platform', '${result.platform.label} via ${result.technology.label}'),
          _Field('Parameters', operation.parameters.isEmpty ? '(none)' : operation.parameters.toString()),
          _Field('Execution time', '${formatNanos(result.elapsedNanos)} (${result.elapsedNanos} ns)'),
          if (result.rawResponse != null) _Field('Native response', result.rawResponse!),
          if (error != null) ...[
            _Field('Error', '${error.code}: ${error.message}', color: theme.colorScheme.error),
            if (error.details != null) _Field('Error details', error.details!, maxLines: 12),
          ],
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {this.color, this.maxLines});

  final String label;
  final String value;
  final Color? color;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(value, maxLines: maxLines, style: monoStyle(context, size: 12, color: color)),
          ),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.result, required this.expectedFailure});

  final NativeCallResult<Object?>? result;
  final bool expectedFailure;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final r = result;
    if (r == null) return Icon(Icons.radio_button_unchecked, color: scheme.outline);
    return switch (r.status) {
      NativeCallStatus.success => Icon(Icons.check_circle, color: scheme.primary),
      NativeCallStatus.unsupported => Icon(Icons.do_not_disturb_on, color: scheme.secondary),
      // A failure the operation was designed to demonstrate is not an error.
      NativeCallStatus.failure when expectedFailure => Icon(Icons.gpp_maybe, color: scheme.tertiary),
      NativeCallStatus.failure => Icon(Icons.cancel, color: scheme.error),
    };
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.highlight = false, this.warning = false, this.mono = false});

  final String text;
  final bool highlight;
  final bool warning;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = warning
        ? (scheme.tertiaryContainer, scheme.onTertiaryContainer)
        : highlight
            ? (scheme.primaryContainer, scheme.onPrimaryContainer)
            : (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(
        text,
        style: mono
            ? monoStyle(context, size: 11, color: fg)
            : Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}
