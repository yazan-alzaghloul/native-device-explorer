import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format.dart';
import '../../domain/models/enums.dart';
import '../../shared/widgets/info_card.dart';
import '../../shared/widgets/native_result_view.dart';
import '../../shared/widgets/section_page.dart';

class HardwarePage extends ConsumerWidget {
  const HardwarePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(hardwareInfoProvider);
    void refresh() => ref.invalidate(hardwareInfoProvider);
    return NativeResultView(
      result: result,
      onRetry: refresh,
      builder: (context, hw) {
        final screen = hw.screen;
        final available = hw.availableMemoryBytes;
        return SectionPage(
          onRefresh: refresh,
          cards: [
            InfoCard(
              title: 'Processor',
              icon: Icons.memory,
              footer: CallFooter(result),
              children: [
                InfoRow('Architecture', hw.cpuArchitecture, mono: true),
                InfoRow('Supported ABIs', hw.supportedAbis.join(', '), mono: true),
                InfoRow('CPU', hw.cpuDescription,
                    note: 'Not exposed (e.g. no machdep.cpu on iOS devices)'),
                InfoRow('SoC manufacturer', hw.socManufacturer, note: 'Requires Android 12+'),
                InfoRow('SoC model', hw.socModel, note: 'Not exposed'),
                InfoRow(
                  'Max frequency',
                  hw.cpuMaxFrequencyMHz == null ? null : '${hw.cpuMaxFrequencyMHz!.round()} MHz',
                  note: 'Not exposed',
                ),
                InfoRow('Processors', '${hw.processorCount}'),
                InfoRow('Active processors', hw.activeProcessorCount?.toString(), note: 'iOS only'),
                InfoRow('Performance cores', hw.performanceCores?.toString(), note: 'Not exposed'),
                InfoRow('Efficiency cores', hw.efficiencyCores?.toString(), note: 'Not exposed'),
                InfoRow('Thermal state', hw.thermalState?.label, note: 'iOS ProcessInfo only'),
              ],
            ),
            InfoCard(
              title: 'Memory',
              icon: Icons.developer_board,
              children: [
                InfoRow('Total RAM', formatBytes(hw.totalMemoryBytes)),
                InfoRow(hw.availableMemoryScope.label, available == null ? null : formatBytes(available),
                    note: 'Unavailable on the simulator'),
                InfoRow('Low-memory state', hw.isLowMemory == null ? null : (hw.isLowMemory! ? 'Yes' : 'No'),
                    note: 'Android only'),
                if (available != null && hw.availableMemoryScope == AvailableMemoryScope.systemWide) ...[
                  const SizedBox(height: 12),
                  UsageMeter(
                    label: 'In use',
                    fraction: 1 - available / hw.totalMemoryBytes,
                    caption: '${formatBytes(hw.totalMemoryBytes - available)} of ${formatBytes(hw.totalMemoryBytes)}',
                  ),
                ],
                if (hw.availableMemoryScope == AvailableMemoryScope.appHeadroom) ...[
                  const SizedBox(height: 8),
                  Text(
                    'iOS exposes no device-wide free-RAM API; this is how much more this app '
                    'may allocate before termination. On the simulator, total RAM is the host Mac\'s.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
            InfoCard(
              title: 'Display',
              icon: Icons.smartphone,
              children: screen == null
                  ? const [InfoRow('Screen', null, note: 'No active window scene yet')]
                  : [
                      InfoRow('Resolution', '${screen.widthPx} × ${screen.heightPx} px', mono: true),
                      InfoRow('Scale factor', '${screen.scaleFactor}×'),
                      InfoRow('Density', screen.densityDpi == null ? null : '${screen.densityDpi} dpi',
                          note: 'iOS exposes no DPI API'),
                      InfoRow('Refresh rate', formatHz(screen.refreshRateHz)),
                      InfoRow(
                        'Supported rates',
                        screen.supportedRefreshRatesHz.isEmpty
                            ? null
                            : screen.supportedRefreshRatesHz.map(formatHz).join(', '),
                        note: 'iOS reports the maximum only',
                      ),
                    ],
            ),
          ],
        );
      },
    );
  }
}
