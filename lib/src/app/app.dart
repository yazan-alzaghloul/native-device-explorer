import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/battery/battery_page.dart';
import '../features/benchmark/benchmark_page.dart';
import '../features/hardware/hardware_page.dart';
import '../features/inspector/inspector_page.dart';
import '../features/overview/overview_page.dart';
import '../features/storage/storage_page.dart';
import '../features/system/system_page.dart';
import 'providers.dart';
import 'sections.dart';
import 'theme.dart';

class NativeDeviceExplorerApp extends ConsumerWidget {
  const NativeDeviceExplorerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Native Device Explorer',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      home: const AppShell(),
    );
  }
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  static Widget pageFor(Section section) => switch (section) {
        Section.overview => const OverviewPage(),
        Section.hardware => const HardwarePage(),
        Section.battery => const BatteryPage(),
        Section.storage => const StoragePage(),
        Section.system => const SystemPage(),
        Section.inspector => const InspectorPage(),
        Section.benchmark => const BenchmarkPage(),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(selectedSectionProvider);
    final section = Section.values[index];
    void select(int i) => ref.read(selectedSectionProvider.notifier).select(i);

    final page = AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: KeyedSubtree(key: ValueKey(section), child: pageFor(section)),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final appBar = AppBar(
          title: Text(width < 600 ? section.navLabel : section.label),
          actions: [PlatformBadge(compact: width < 600), const SizedBox(width: 4), const ThemeModeButton(), const SizedBox(width: 8)],
        );

        if (width < 600) {
          return Scaffold(
            appBar: appBar,
            drawer: NavigationDrawer(
              selectedIndex: index,
              onDestinationSelected: (i) {
                select(i);
                Navigator.of(context).pop();
              },
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(28, 20, 16, 12),
                  child: Text('Native Device Explorer', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                for (final s in Section.values)
                  NavigationDrawerDestination(
                    icon: Icon(s.icon),
                    selectedIcon: Icon(s.selectedIcon),
                    label: Text(s.navLabel),
                  ),
              ],
            ),
            body: page,
          );
        }

        return Scaffold(
          appBar: appBar,
          body: Row(
            children: [
              NavigationRail(
                extended: width >= 1200,
                selectedIndex: index,
                onDestinationSelected: select,
                labelType: width >= 1200 ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                destinations: [
                  for (final s in Section.values)
                    NavigationRailDestination(
                      icon: Icon(s.icon),
                      selectedIcon: Icon(s.selectedIcon),
                      label: Text(s.navLabel),
                    ),
                ],
              ),
              Expanded(child: page),
            ],
          ),
        );
      },
    );
  }
}

/// Shows which platform and interop technology answer the native calls.
class PlatformBadge extends ConsumerWidget {
  const PlatformBadge({super.key, this.compact = false});

  /// Phone width: show only the technology so the page title fits.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(deviceInfoRepositoryProvider);
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: '${repo.platform.label} · ${repo.technology.label}: ${repo.technology.description}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt, size: 16, color: scheme.onSecondaryContainer),
            const SizedBox(width: 4),
            Text(
              compact ? repo.technology.label : '${repo.platform.label} · ${repo.technology.label}',
              style: monoStyle(context, size: 12, color: scheme.onSecondaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

class ThemeModeButton extends ConsumerWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return IconButton(
      tooltip: 'Theme: ${mode.name}',
      onPressed: ref.read(themeModeProvider.notifier).cycle,
      icon: Icon(switch (mode) {
        ThemeMode.system => Icons.brightness_auto,
        ThemeMode.light => Icons.light_mode,
        ThemeMode.dark => Icons.dark_mode,
      }),
    );
  }
}
