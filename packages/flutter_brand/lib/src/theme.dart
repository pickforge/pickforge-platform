import 'package:flutter/material.dart';

import 'tokens.g.dart';

bool forgeReducedMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);
Duration forgeDuration(BuildContext context, Duration duration) =>
    forgeReducedMotion(context) ? Duration.zero : duration;

@immutable
class ForgeTheme extends ThemeExtension<ForgeTheme> {
  const ForgeTheme({this.accent = ForgeColors.ember}) : _brasa = false;

  /// Panteão only. Other apps use the default Pontilhado palette.
  const ForgeTheme.brasaEditorial({this.accent = ForgeColors.ember})
    : _brasa = true;
  final bool _brasa;
  Color get ground => _brasa ? ForgeBrasaEditorial.ground : ForgeColors.ground;
  Color get surfaceNeutral =>
      _brasa ? ForgeBrasaEditorial.surfaceNeutral : ForgeColors.surface1;
  Color get surface1 =>
      _brasa ? ForgeBrasaEditorial.surface1 : ForgeColors.surface1;
  Color get surface2 =>
      _brasa ? ForgeBrasaEditorial.surface2 : ForgeColors.surface2;
  Color get group => _brasa ? ForgeBrasaEditorial.group : ForgeColors.group;
  Color get field => _brasa ? ForgeBrasaEditorial.field : ForgeColors.field;
  Color get selection =>
      _brasa ? ForgeBrasaEditorial.selection : ForgeColors.selection;
  Duration get state => _brasa ? ForgeBrasaEditorial.state : ForgeMotion.state;
  Duration get panel => _brasa ? ForgeBrasaEditorial.panel : ForgeMotion.panel;

  final Color accent;
  static ForgeTheme of(BuildContext context) =>
      Theme.of(context).extension<ForgeTheme>() ?? const ForgeTheme();
  ForgeTheme withAccent(Color color) => copyWith(accent: color);
  @override
  ForgeTheme copyWith({Color? accent}) => _brasa
      ? ForgeTheme.brasaEditorial(accent: accent ?? this.accent)
      : ForgeTheme(accent: accent ?? this.accent);
  @override
  ForgeTheme lerp(ForgeTheme? other, double t) => other == null
      ? this
      : (t < 0.5 ? this : other).withAccent(
          Color.lerp(accent, other.accent, t)!,
        );
  static const _package = 'pickforge_brand';
  static const label = ForgeAppScale.label;
  static const value = ForgeAppScale.value;
  static const stateLabel = ForgeAppScale.stateLabel;

  /// Apply to uppercase text. TextStyle does not change the caller's casing.
  static const sectionLabel = ForgeAppScale.sectionLabel;
  static const code = ForgeAppScale.code;

  /// Long text people read, such as chat messages. Touch platforms get the
  /// larger size. The system text scale still applies on top.
  static TextStyle reading(TargetPlatform platform) => switch (platform) {
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => ForgeAppScale.readingDesktop,
    _ => ForgeAppScale.reading,
  };
  ThemeData get data {
    final colors = ColorScheme.dark(
      primary: ForgeColors.marble,
      onPrimary: ForgeColors.onMarble,
      secondary: ForgeColors.ember,
      onSecondary: ForgeColors.onEmber,
      surface: ground,
      onSurface: ForgeColors.ink,
      onSurfaceVariant: ForgeColors.body,
      surfaceBright: group,
      surfaceContainerLow: surfaceNeutral,
      surfaceContainer: surfaceNeutral,
      surfaceContainerHigh: surface2,
      surfaceContainerHighest: group,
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
        selectionColor: selection,
        selectionHandleColor: accent,
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: ForgeAppScale.screenTitle.copyWith(
          color: ForgeColors.ink,
        ),
        headlineMedium: ForgeAppScale.approvalTitle.copyWith(
          color: ForgeColors.ink,
        ),
        titleLarge: ForgeAppScale.headerTitle.copyWith(color: ForgeColors.ink),
        titleMedium: base.textTheme.titleMedium!.merge(ForgeAppScale.rowTitle),
        bodyMedium: base.textTheme.bodyMedium!
            .merge(ForgeAppScale.body)
            .copyWith(color: ForgeColors.body),
        labelLarge: label.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        labelMedium: label,
        labelSmall: stateLabel,
      ),
    );
  }
}

/// Visual metrics only. Leaves the platform text scaler and hit targets intact.
enum ForgeControlScale {
  original(ForgeSpacing.lg, 16),
  compact(ForgeSpacing.md, 15);

  const ForgeControlScale(this.gap, this.fontSize);
  final double gap, fontSize;
}
