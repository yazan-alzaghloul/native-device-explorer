import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format.dart';
import '../../shared/widgets/info_card.dart';
import '../../shared/widgets/native_result_view.dart';
import '../../shared/widgets/section_page.dart';

class StoragePage extends ConsumerWidget {
  const StoragePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(storageInfoProvider);
    void refresh() => ref.invalidate(storageInfoProvider);
    return NativeResultView(
      result: result,
      onRetry: refresh,
      builder: (context, s) {
        final fsPercent = s.filesystemUsagePercent;
        return SectionPage(
          onRefresh: refresh,
          cards: [
            InfoCard(
              title: 'App-accessible storage',
              icon: Icons.folder_open,
              footer: CallFooter(result),
              children: [
                UsageMeter(
                  label: 'Unavailable to the app',
                  fraction: s.appUsagePercent / 100,
                  caption: '${formatBytes(s.appAvailableBytes, decimal: true)} available of '
                      '${formatBytes(s.appTotalBytes, decimal: true)}',
                ),
                const SizedBox(height: 12),
                InfoRow('Volume size', formatBytes(s.appTotalBytes, decimal: true)),
                InfoRow('Available to app', formatBytes(s.appAvailableBytes, decimal: true)),
                InfoRow('Measured at', s.appStoragePath, mono: true),
                const SizedBox(height: 4),
                Text(s.appAvailableMeaning, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            InfoCard(
              title: 'Filesystem / device storage',
              icon: Icons.storage,
              children: [
                if (fsPercent != null) ...[
                  UsageMeter(
                    label: 'Used',
                    fraction: fsPercent / 100,
                    caption: '${formatBytes(s.filesystemFreeBytes, decimal: true)} free of '
                        '${formatBytes(s.filesystemTotalBytes, decimal: true)}',
                  ),
                  const SizedBox(height: 12),
                ],
                InfoRow('Total capacity',
                    s.filesystemTotalBytes == null ? null : formatBytes(s.filesystemTotalBytes, decimal: true),
                    note: 'Not accessible'),
                InfoRow('Free',
                    s.filesystemFreeBytes == null ? null : formatBytes(s.filesystemFreeBytes, decimal: true),
                    note: 'Not accessible'),
                const SizedBox(height: 4),
                Text(s.filesystemMeaning, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const InfoCard(
              title: 'Why two numbers?',
              icon: Icons.help_outline,
              children: [
                Text(
                  'Apps are sandboxed. "App-accessible" is what this app can actually write on the '
                  'volume holding its data. The filesystem/device figure describes the whole storage, '
                  'including space reserved for the OS, which no app can use. Neither platform lets '
                  'an app list other apps\' usage without special permissions.',
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
