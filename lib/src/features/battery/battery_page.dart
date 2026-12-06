import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/models/battery_info.dart';
import '../../domain/models/enums.dart';
import '../../shared/widgets/info_card.dart';
import '../../shared/widgets/native_result_view.dart';
import '../../shared/widgets/section_page.dart';

class BatteryPage extends ConsumerStatefulWidget {
  const BatteryPage({super.key});

  static const pollInterval = Duration(seconds: 5);

  @override
  ConsumerState<BatteryPage> createState() => _BatteryPageState();
}

class _BatteryPageState extends ConsumerState<BatteryPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Battery reads are cheap synchronous calls, so polling is simpler than a
    // native broadcast-receiver/notification bridge (which would need
    // callbacks from native into Dart).
    _timer = Timer.periodic(BatteryPage.pollInterval, (_) => ref.invalidate(batteryInfoProvider));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(batteryInfoProvider);
    void refresh() => ref.invalidate(batteryInfoProvider);
    return NativeResultView(
      result: result,
      onRetry: refresh,
      builder: (context, battery) => SectionPage(
        onRefresh: refresh,
        cards: [
          InfoCard(
            title: 'Charge',
            icon: Icons.battery_charging_full,
            footer: CallFooter(result),
            trailing: Text('auto-refresh 5 s', style: Theme.of(context).textTheme.labelSmall),
            children: [BatteryGauge(battery: battery)],
          ),
          InfoCard(
            title: 'Details',
            icon: Icons.info_outline,
            children: [
              InfoRow('Status', battery.status.label),
              InfoRow('Charging source', battery.chargingSource?.label,
                  note: 'Not exposed by iOS public APIs'),
              InfoRow('Health', battery.health?.label, note: 'Not exposed by iOS public APIs'),
              InfoRow('Technology', battery.technology, note: 'Not exposed'),
              InfoRow(
                'Temperature',
                battery.temperatureCelsius == null ? null : '${battery.temperatureCelsius!.toStringAsFixed(1)} °C',
                note: 'Not exposed by iOS public APIs',
              ),
              InfoRow('Voltage', battery.voltageMillivolts == null ? null : '${battery.voltageMillivolts} mV',
                  note: 'Not exposed by iOS public APIs'),
              InfoRow('Charge cycles', battery.cycleCount?.toString(), note: 'Android 14+ only'),
              InfoRow('Low Power Mode',
                  battery.isLowPowerMode == null ? null : (battery.isLowPowerMode! ? 'On' : 'Off'),
                  note: 'iOS only'),
            ],
          ),
        ],
      ),
    );
  }
}

class BatteryGauge extends StatelessWidget {
  const BatteryGauge({required this.battery, super.key});

  final BatteryInfo battery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = battery.levelPercent;
    final color = level == null
        ? theme.colorScheme.outline
        : level <= 15
            ? theme.colorScheme.error
            : level <= 30
                ? theme.colorScheme.tertiary
                : theme.colorScheme.primary;
    return Row(
      children: [
        SizedBox.square(
          dimension: 112,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: (level ?? 0) / 100,
                strokeWidth: 10,
                color: color,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
              Center(
                child: Text(
                  level == null ? '—' : '$level%',
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(battery.status.label, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                level == null
                    ? 'The platform reports the level as unknown (always the case on the iOS simulator).'
                    : battery.status == BatteryChargingStatus.charging
                        ? 'Connected to power'
                        : 'Running on battery',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
