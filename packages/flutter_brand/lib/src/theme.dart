import 'package:flutter/material.dart';

import 'tokens.g.dart';

bool forgeReducedMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);
Duration forgeDuration(BuildContext context, Duration duration) =>
    forgeReducedMotion(context) ? Duration.zero : duration;

@immutable
class ForgeTheme extends ThemeExtension<ForgeTheme> {
  const ForgeTheme({this.accent = ForgeColors.ember});
  final Color accent;
  static ForgeTheme of(BuildContext context) =>
      Theme.of(context).extension<ForgeTheme>() ?? const ForgeTheme();
  ForgeTheme withAccent(Color color) => copyWith(accent: color);
  @override
  ForgeTheme copyWith({Color? accent}) =>
      ForgeTheme(accent: accent ?? this.accent);
  @override
  ForgeTheme lerp(ForgeTheme? other, double t) =>
      other == null ? this : withAccent(Color.lerp(accent, other.accent, t)!);
  static const _package = 'pickforge_brand';
  static const label = ForgeAppScale.label;
  static const value = ForgeAppScale.value;
  static const stateLabel = ForgeAppScale.stateLabel;

  /// Apply to uppercase text. TextStyle does not change the caller's casing.
  static const sectionLabel = ForgeAppScale.sectionLabel;
  static const code = ForgeAppScale.code;
  static TextStyle _title(double size, double height) => TextStyle(
    fontFamily: 'GFS Didot',
    package: _package,
    fontSize: size,
    height: height,
    color: ForgeColors.ink,
    fontWeight: FontWeight.w400,
  );
  ThemeData get data {
    const colors = ColorScheme.dark(
      primary: ForgeColors.marble,
      onPrimary: ForgeColors.onMarble,
      secondary: ForgeColors.ember,
      onSecondary: ForgeColors.onEmber,
      surface: ForgeColors.ground,
      onSurface: ForgeColors.ink,
      onSurfaceVariant: ForgeColors.body,
      surfaceBright: ForgeColors.group,
      surfaceContainerLow: ForgeColors.surface1,
      surfaceContainer: ForgeColors.surface1,
      surfaceContainerHigh: ForgeColors.surface2,
      surfaceContainerHighest: ForgeColors.group,
      error: ForgeColors.error,
      onError: ForgeColors.brandBlack,
      outline: ForgeColors.muted,
      outlineVariant: ForgeColors.hairline,
      scrim: ForgeColors.scrim,
      surfaceTint: Colors.transparent,
    );
    final base = ThemeData(
      colorScheme: colors,
      fontFamily: 'Geist',
      package: _package,
      extensions: [this],
      splashFactory: NoSplash.splashFactory,
      focusColor: ForgeColors.marble,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionColor: ForgeColors.selection,
        selectionHandleColor: accent,
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: _title(28, 1.08),
        headlineMedium: _title(26, 1.1),
        titleLarge: _title(21, 1.12),
        titleMedium: base.textTheme.titleMedium!.copyWith(
          fontSize: 15,
          height: 1.3,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: base.textTheme.bodyMedium!.copyWith(
          fontSize: 15,
          height: 1.45,
          color: ForgeColors.body,
        ),
        labelLarge: label.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        labelMedium: label,
        labelSmall: stateLabel,
      ),
    );
  }
}
