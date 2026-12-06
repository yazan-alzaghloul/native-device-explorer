import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/native_call_result.dart';
import '../../shared/widgets/info_card.dart';
import '../../shared/widgets/native_result_view.dart';
import '../../shared/widgets/section_page.dart';

class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(deviceInfoProvider);
    final hardware = ref.watch(hardwareInfoProvider);
    final battery = ref.watch(batteryInfoProvider);
    final storage = ref.watch(storageInfoProvider);
    final repo = ref.watch(deviceInfoRepositoryProvider);

    void refreshAll() {
      ref
        ..invalidate(deviceInfoProvider)
        ..invalidate(hardwareInfoProvider)
        ..invalidate(batteryInfoProvider)
        ..invalidate(storageInfoProvider);
    }

    void open(Section section) => ref.read(selectedSectionProvider.notifier).select(section.index);

    final calls = <NativeCallResult<Object?>>[device, hardware, battery, storage];
    final totalNanos = calls.fold<int>(0, (sum, c) => sum + c.elapsedNanos);
    final failures = calls.where((c) => !c.isSuccess).length;

    return SectionPage(
      onRefresh: refreshAll,
      header: NativeResultView(
        result: device,
        onRetry: () => ref.invalidate(deviceInfoProvider),
        builder: (context, d) => _DeviceHero(
          title: '${d.manufacturer} ${d.model}',
          subtitle: '${d.operatingSystem} ${d.osVersion}'
              '${d.apiLevel == null ? '' : ' · API ${d.apiLevel}'}'
              ' · ${d.architecture}',
          identifier: d.modelIdentifier,
          isPhysical: d.isPhysicalDevice,
          onTap: () => open(Section.system),
        ),
      ),
      cards: [
        _Tile(
          title: 'Battery',
          icon: Icons.battery_std,
          onTap: () => open(Section.battery),
          result: battery,
          builder: (b) => (
            headline: b.levelPercent == null ? 'Unknown' : '${b.levelPercent}%',
            detail: b.status.label,
            fraction: b.levelPercent == null ? null : b.levelPercent! / 100,
          ),
        ),
        _Tile(
          title: 'Memory',
          icon: Icons.developer_board,
          onTap: () => open(Section.hardware),
          result: hardware,
          builder: (h) {
            final free = h.availableMemoryBytes;
            final systemWide = h.availableMemoryScope == AvailableMemoryScope.systemWide;
            return (
              headline: formatBytes(h.totalMemoryBytes),
              detail: free == null
                  ? '${h.processorCount} processors'
                  : '${formatBytes(free)} ${systemWide ? 'available' : 'app headroom'} · ${h.processorCount} CPUs',
              fraction: free != null && systemWide ? 1 - free / h.totalMemoryBytes : null,
            );
          },
        ),
        _Tile(
          title: 'Storage',
          icon: Icons.storage,
          onTap: () => open(Section.storage),
          result: storage,
          builder: (s) => (
            headline: '${formatBytes(s.appAvailableBytes, decimal: true)} free',
            detail: 'of ${formatBytes(s.appTotalBytes, decimal: true)} (app volume)',
            fraction: s.appUsagePercent / 100,
          ),
        ),
        _Tile(
          title: 'Display',
          icon: Icons.smartphone,
          onTap: () => open(Section.hardware),
          result: hardware,
          builder: (h) {
            final screen = h.screen;
            return (
              headline: screen == null ? 'No screen' : '${screen.widthPx} × ${screen.heightPx}',
              detail: screen == null
                  ? 'No active scene'
                  : '${formatHz(screen.refreshRateHz)} · ${screen.scaleFactor}×'
                      '${screen.densityDpi == null ? '' : ' · ${screen.densityDpi} dpi'}',
              fraction: null,
            );
          },
        ),
        InfoCard(
          title: 'Native interop',
          icon: Icons.swap_horiz,
          trailing: TextButton(onPressed: () => open(Section.inspector), child: const Text('Inspect')),
          children: [
            InfoRow('Platform', repo.platform.label),
            InfoRow('Technology', repo.technology.label),
            InfoRow('Calls on this screen', '${calls.length} synchronous'),
            InfoRow('Total native time', formatNanos(totalNanos), mono: true),
            InfoRow('Failures', '$failures'),
          ],
        ),
      ],
    );
  }
}

typedef _TileData = ({String headline, String detail, double? fraction});

class _Tile<T> extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.icon,
    required this.onTap,
    required this.result,
    required this.builder,
    super.key,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final NativeCallResult<T> result;
  final _TileData Function(T value) builder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = result.isSuccess ? builder(result.requireValue) : null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
                  Text(formatNanos(result.elapsedNanos), style: monoStyle(context, size: 11)),
                  Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 12),
              if (data == null)
                Text(
                  result.error?.message ?? 'Unavailable',
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                )
              else ...[
                Text(data.headline,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(data.detail,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                if (data.fraction != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: data.fraction!.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceHero extends StatelessWidget {
  const _DeviceHero({
    required this.title,
    required this.subtitle,
    required this.identifier,
    required this.isPhysical,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String? identifier;
  final bool isPhysical;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Icon(Icons.phone_iphone, size: 48, color: scheme.onPrimaryContainer),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onPrimaryContainer)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          avatar: Icon(isPhysical ? Icons.verified : Icons.computer, size: 16),
                          label: Text(isPhysical ? 'Physical device' : 'Emulator / Simulator'),
                        ),
                        if (identifier != null) Chip(label: Text(identifier!)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
