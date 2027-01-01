import 'package:flutter/material.dart';

import 'brand_colors.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(lightColorScheme);

  static ThemeData get dark => _build(darkColorScheme);

  static TextTheme _textTheme(ColorScheme scheme) {
    final base = Typography.material2021(colorScheme: scheme);
    final colored = (scheme.brightness == Brightness.dark ? base.white : base.black).merge(base.englishLike);
    return colored
        .apply(
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
          decorationColor: scheme.onSurface,
        )
        .copyWith(
          bodyLarge: colored.bodyLarge?.copyWith(
            fontSize: 16,
            height: 24 / 16,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w400,
            color: scheme.onSurface,
          ),
        )
        ._withEvenLeading();
  }

  static ThemeData _build(ColorScheme scheme) {
    final textTheme = _textTheme(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        toolbarHeight: 64,
        actionsPadding: const EdgeInsetsDirectional.only(end: 4),
        foregroundColor: scheme.onSurface,
        iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
        actionsIconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 24),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.primary),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        scrimColor: scheme.scrim.withValues(alpha: 0.32),
        width: 360,
        elevation: 1,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(16)),
        ),
        endShape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.horizontal(start: Radius.circular(16)),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(3),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4))),
          ),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 8)),
        ),
      ),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(112, 48)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
          foregroundColor: WidgetStatePropertyAll(scheme.onSurface),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(28))),
        titleTextStyle: textTheme.headlineSmall?.copyWith(color: scheme.onSurface),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected) ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
            size: 24,
          ),
        ),
      ),
    );
  }
}

extension on TextTheme {
  TextTheme _withEvenLeading() {
    TextStyle? even(TextStyle? style) => style?.copyWith(leadingDistribution: TextLeadingDistribution.even);
    return TextTheme(
      displayLarge: even(displayLarge),
      displayMedium: even(displayMedium),
      displaySmall: even(displaySmall),
      headlineLarge: even(headlineLarge),
      headlineMedium: even(headlineMedium),
      headlineSmall: even(headlineSmall),
      titleLarge: even(titleLarge),
      titleMedium: even(titleMedium),
      titleSmall: even(titleSmall),
      bodyLarge: even(bodyLarge),
      bodyMedium: even(bodyMedium),
      bodySmall: even(bodySmall),
      labelLarge: even(labelLarge),
      labelMedium: even(labelMedium),
      labelSmall: even(labelSmall),
    );
  }
}

extension ComposeText on BuildContext {
  TextStyle composeBody({double fontSize = 16, Color? color, FontWeight? fontWeight}) {
    final base = Theme.of(this).textTheme.bodyLarge!;
    return base.copyWith(
      fontSize: fontSize,
      height: 24 / fontSize,
      color: color ?? base.color,
      fontWeight: fontWeight ?? base.fontWeight,
    );
  }
}
