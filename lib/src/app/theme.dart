import 'package:material_ui/material_ui.dart';

const _seed = Color(0xFF00796B);

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    visualDensity: VisualDensity.standard,
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide.none,
      backgroundColor: scheme.secondaryContainer,
      labelStyle: TextStyle(color: scheme.onSecondaryContainer, fontWeight: FontWeight.w500),
      shape: const StadiumBorder(),
    ),
    navigationRailTheme: NavigationRailThemeData(backgroundColor: scheme.surfaceContainer),
  );
}

/// Monospace style for API names, raw native responses and numbers.
TextStyle monoStyle(BuildContext context, {double? size, Color? color}) =>
    Theme.of(context).textTheme.bodySmall!.copyWith(
          fontFamily: 'monospace',
          fontFamilyFallback: const ['Menlo', 'Courier'],
          fontSize: size,
          color: color,
        );
