import 'package:material_ui/material_ui.dart';

/// Scrollable, width-constrained page body that lays [cards] out in one or
/// two columns depending on available width.
class SectionPage extends StatelessWidget {
  const SectionPage({required this.cards, super.key, this.onRefresh, this.header});

  final List<Widget> cards;
  final Widget? header;

  /// Pull-to-refresh. Native reads are synchronous, so this completes at once.
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final body = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(0.0, 1200.0);
        final columns = width >= 840 ? 2 : 1;
        const gap = 16.0;
        final padding = width >= 600 ? 24.0 : 16.0;
        // Android reports a zero-size viewport for a frame at startup/resume;
        // never hand a negative width to SizedBox.
        final cardWidth = ((width - padding * 2 - gap * (columns - 1)) / columns).clamp(0.0, double.infinity);
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(padding),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (header != null) ...[header!, const SizedBox(height: gap)],
                    Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [for (final c in cards) SizedBox(width: cardWidth, child: c)],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
    if (onRefresh == null) return body;
    return RefreshIndicator(onRefresh: () async => onRefresh!(), child: body);
  }
}
