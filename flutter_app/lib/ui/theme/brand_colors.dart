import 'package:flutter/material.dart';

abstract final class BrandColors {
  static const Color tekhelet = Color(0xFF1C5F80);
  static const Color tekheletDeep = Color(0xFF0F3346);
  static const Color tekheletBright = Color(0xFF2F9EC4);
  static const Color tekheletLight = Color(0xFF8CCDEA);
  static const Color gold = Color(0xFFE3B24C);
  static const Color goldDeep = Color(0xFFB5852A);
  static const Color goldSoft = Color(0xFFF0CD82);
  static const Color parchment = Color(0xFFF3EAD6);
}

const ColorScheme lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: BrandColors.tekhelet,
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFC4E4F2),
  onPrimaryContainer: Color(0xFF06202C),
  inversePrimary: Color(0xFFD0BCFF),
  secondary: BrandColors.goldDeep,
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFF7E4BB),
  onSecondaryContainer: Color(0xFF241A00),
  tertiary: Color(0xFF3E6A57),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFFFD8E4),
  onTertiaryContainer: Color(0xFF31111D),
  error: Color(0xFFB3261E),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFF9DEDC),
  onErrorContainer: Color(0xFF410E0B),
  surface: Color(0xFFFBF7EF),
  onSurface: Color(0xFF1B1C1A),
  surfaceContainerHighest: Color(0xFFE4E2D8),
  onSurfaceVariant: Color(0xFF47483F),
  surfaceDim: Color(0xFFDED8E1),
  surfaceBright: Color(0xFFFEF7FF),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF7F2FA),
  surfaceContainer: Color(0xFFF3EDF7),
  surfaceContainerHigh: Color(0xFFECE6F0),
  outline: Color(0xFF787869),
  outlineVariant: Color(0xFFCAC4D0),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFF322F35),
  onInverseSurface: Color(0xFFF5EFF7),
  surfaceTint: BrandColors.tekhelet,
);

const ColorScheme darkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: BrandColors.tekheletLight,
  onPrimary: Color(0xFF00344A),
  primaryContainer: Color(0xFF124A64),
  onPrimaryContainer: Color(0xFFC4E4F2),
  inversePrimary: Color(0xFF6750A4),
  secondary: BrandColors.gold,
  onSecondary: Color(0xFF3D2E00),
  secondaryContainer: Color(0xFF574319),
  onSecondaryContainer: Color(0xFFF7E4BB),
  tertiary: Color(0xFFA6D0BC),
  onTertiary: Color(0xFF0C3B2A),
  tertiaryContainer: Color(0xFF633B48),
  onTertiaryContainer: Color(0xFFFFD8E4),
  error: Color(0xFFF2B8B5),
  onError: Color(0xFF601410),
  errorContainer: Color(0xFF8C1D18),
  onErrorContainer: Color(0xFFF9DEDC),
  surface: Color(0xFF0E1518),
  onSurface: Color(0xFFE1E3DE),
  surfaceContainerHighest: Color(0xFF44483F),
  onSurfaceVariant: Color(0xFFC5C8BB),
  surfaceDim: Color(0xFF141218),
  surfaceBright: Color(0xFF3B383E),
  surfaceContainerLowest: Color(0xFF0F0D13),
  surfaceContainerLow: Color(0xFF1D1B20),
  surfaceContainer: Color(0xFF211F26),
  surfaceContainerHigh: Color(0xFF2B2930),
  outline: Color(0xFF8E9285),
  outlineVariant: Color(0xFF49454F),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFFE6E0E9),
  onInverseSurface: Color(0xFF322F35),
  surfaceTint: BrandColors.tekheletLight,
);
