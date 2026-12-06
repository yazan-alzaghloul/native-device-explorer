import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../domain/models/native_call_result.dart';

/// Renders a [NativeCallResult]: the success builder, or an error /
/// unsupported state with the native error details and a retry action.
class NativeResultView<T> extends StatelessWidget {
  const NativeResultView({required this.result, required this.builder, required this.onRetry, super.key});

  final NativeCallResult<T> result;
  final Widget Function(BuildContext context, T value) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (result.isSuccess) return builder(context, result.requireValue);
    return NativeErrorCard(result: result, onRetry: onRetry);
  }
}

class NativeErrorCard extends StatelessWidget {
  const NativeErrorCard({required this.result, required this.onRetry, super.key});

  final NativeCallResult<Object?> result;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unsupported = result.status == NativeCallStatus.unsupported;
    final color = unsupported ? theme.colorScheme.secondary : theme.colorScheme.error;
    final error = result.error;
    return Card(
      color: unsupported ? theme.colorScheme.secondaryContainer : theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(unsupported ? Icons.do_not_disturb_on_outlined : Icons.error_outline, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    unsupported ? 'Not supported here' : 'Native call failed',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(result.apiName, style: monoStyle(context)),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text('${error.code}: ${error.message}', style: theme.textTheme.bodyMedium),
              if (error.details != null)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Details'),
                  children: [
                    SelectableText(
                      error.details!,
                      style: monoStyle(context, size: 11),
                      maxLines: 20,
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "via JNIgen · 14.2 µs" line shown under every section.
class CallFooter extends StatelessWidget {
  const CallFooter(this.result, {super.key});

  final NativeCallResult<Object?> result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Row(
      children: [
        Icon(Icons.bolt, size: 14, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            'via ${result.technology.label} · ${formatNanos(result.elapsedNanos)} · ${result.apiName}',
            style: style,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
