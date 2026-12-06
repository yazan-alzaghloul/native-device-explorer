import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/format.dart';
import '../../shared/widgets/info_card.dart';
import '../../shared/widgets/native_result_view.dart';
import '../../shared/widgets/section_page.dart';

class SystemPage extends ConsumerWidget {
  const SystemPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(systemInfoProvider);
    void refresh() => ref.invalidate(systemInfoProvider);
    return NativeResultView(
      result: result,
      onRetry: refresh,
      builder: (context, s) => SectionPage(
        onRefresh: refresh,
        cards: [
          InfoCard(
            title: 'Operating system',
            icon: Icons.layers_outlined,
            footer: CallFooter(result),
            children: [
              InfoRow('OS', '${s.osName} ${s.osVersion}'),
              InfoRow('API level', s.apiLevel?.toString(), note: 'iOS has no separate API level'),
              InfoRow('Build', s.buildId, mono: true),
              InfoRow('Kernel', s.kernelVersion, mono: true, note: 'Not accessible'),
              InfoRow('Architecture', s.architecture, mono: true),
              InfoRow('Runtime', s.runtimeVersion, note: 'Android (ART) only'),
              InfoRow('Uptime', formatUptime(s.uptime)),
            ],
          ),
          InfoCard(
            title: 'Device & region',
            icon: Icons.public,
            children: [
              InfoRow('Manufacturer', s.manufacturer),
              InfoRow('Model', s.model, mono: true),
              InfoRow('Locale', s.locale, mono: true),
              InfoRow('Time zone', s.timeZone, mono: true),
            ],
          ),
          InfoCard(
            title: 'Application',
            icon: Icons.apps,
            children: [
              InfoRow('Identifier', s.appIdentifier, mono: true),
              InfoRow('Version', s.appVersion),
              InfoRow('Build number', s.appBuildNumber),
            ],
          ),
        ],
      ),
    );
  }
}
