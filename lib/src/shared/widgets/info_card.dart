import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class InfoCard extends StatelessWidget {
  const InfoCard({
    required this.title,
    required this.icon,
    required this.children,
    super.key,
    this.trailing,
    this.footer,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            ...children,
            if (footer != null) ...[const SizedBox(height: 12), footer!],
          ],
        ),
      ),
    );
  }
}

/// One label/value line. A null [value] renders as an explicit "not exposed"
/// marker rather than an empty string, so unsupported data is visible.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.note, this.mono = false});

  final String label;
  final String? value;

  /// Explains a null value (e.g. "Not exposed by iOS public APIs").
  final String? note;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final valueWidget = value == null
        ? Tooltip(
            message: note ?? 'Not available on this platform',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.block, size: 14, color: muted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    note ?? 'Not available',
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted, fontStyle: FontStyle.italic),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          )
        : SelectableText(
            value!,
            textAlign: TextAlign.end,
            style: mono
                ? monoStyle(context, size: 13)
                : theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: valueWidget),
          ),
        ],
      ),
    );
  }
}

class UsageMeter extends StatelessWidget {
  const UsageMeter({required this.fraction, required this.label, super.key, this.caption});

  final double fraction;
  final String label;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clamped = fraction.clamp(0.0, 1.0);
    final color = clamped > 0.9
        ? theme.colorScheme.error
        : clamped > 0.75
            ? theme.colorScheme.tertiary
            : theme.colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.labelLarge)),
            Text('${(clamped * 100).toStringAsFixed(1)}%',
                style: theme.textTheme.labelLarge?.copyWith(color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: clamped,
            minHeight: 10,
            color: color,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 6),
          Text(caption!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}
