// Generated from design-tokens.v3.json v3.6.0 by tool/sync_tokens.dart.
import 'package:flutter/widgets.dart';

abstract final class ForgeColors {
  static const brandBlack = Color(0xFF0A0A0B);
  static const ground = Color(0xFF222225);
  static const surface1 = Color(0xFF352C29);
  static const surface2 = Color(0xFF353538);
  static const group = Color(0xFF47403E);
  static const field = Color(0xFF47423F);
  static const selection = Color(0xFF51423B);
  static const ink = Color(0xFFF2F2F3);
  static const body = Color(0xFFDFDCDD);
  static const muted = Color(0xFFBDB6B1);
  static const hairline = Color(0x1AFFFFFF);
  static const marble = Color(0xFFE9E6DF);
  static const onMarble = Color(0xFF0A0A0B);
  static const ember = Color(0xFFFF7A1A);
  static const onEmber = Color(0xFF0A0A0B);
  static const error = Color(0xFFF2777A);
  static const done = Color(0xFF5DB8A6);
  static const link = Color(0xFF6AA8FF);
  static const model = Color(0xFFA78BFA);
  static const scrim = Color(0xA30A0A0B);
}

abstract final class ForgeBrasaEditorial {
  static const ground = Color(0xFF1C1B1D);
  static const surfaceNeutral = Color(0xFF232327);
  static const surface2 = Color(0xFF2C2C30);
  static const group = Color(0xFF34343A);
  static const field = Color(0xFF2C2C30);
  static const surface1 = Color(0xFF2F2724);
  static const selection = Color(0xFF302B29);
  static const softFloat = BoxShadow(
    offset: Offset(0, 10),
    blurRadius: 28,
    spreadRadius: -6,
    color: Color(0x40000000),
  );
  static const double primaryHeight = 40;
  static const double secondaryHeight = 38;
  static const double stageHeight = 44;
  static const double stageBust = 150;
  static const state = Duration(milliseconds: 280);
  static const panel = Duration(milliseconds: 300);
}

abstract final class ForgeAppScale {
  static const screenTitle = TextStyle(
    fontFamily: 'GFS Didot',
    package: 'pickforge_brand',
    fontSize: 28,
    fontWeight: FontWeight.w400,
    height: 1.08,
  );
  static const approvalTitle = TextStyle(
    fontFamily: 'GFS Didot',
    package: 'pickforge_brand',
    fontSize: 26,
    fontWeight: FontWeight.w400,
    height: 1.1,
  );
  static const headerTitle = TextStyle(
    fontFamily: 'GFS Didot',
    package: 'pickforge_brand',
    fontSize: 21,
    fontWeight: FontWeight.w400,
    height: 1.12,
  );
  static const reading = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 24 / 17,
  );
  static const readingDesktop = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 21.3 / 15,
  );
  static const body = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );
  static const rowTitle = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );
  static const preview = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );
  static const code = TextStyle(
    fontFamily: 'IBM Plex Mono',
    package: 'pickforge_brand',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );
  static const label = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.35,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const value = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
    color: ForgeColors.muted,
  );
  static const stateLabel = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
    color: ForgeColors.muted,
  );
  static const sectionLabel = TextStyle(
    fontFamily: 'Geist',
    package: 'pickforge_brand',
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
    letterSpacing: 11 * 0.08,
  );
}

/// What a small icon or a short word means. Never a fill or a card edge, and
/// never the light of a character, which is `ForgeTheme.accent`.
enum ForgeStatus {
  /// Done or allowed.
  done(ForgeColors.done),

  /// Waiting on the person.
  waiting(ForgeColors.ember),

  /// Failed or blocked.
  failed(ForgeColors.error),

  /// Link or source.
  link(ForgeColors.link),

  /// AI model.
  model(ForgeColors.model);

  const ForgeStatus(this.color);
  final Color color;
}

abstract final class ForgeAccents {
  static const brasa = Color(0xFFFF7A1A);
  static const ambar = Color(0xFFF2C230);
  static const verdete = Color(0xFF5DB8A6);
  static const ceu = Color(0xFF6AA8FF);
  static const lilas = Color(0xFFA78BFA);
  static const rosa = Color(0xFFF472A0);
  static const folha = Color(0xFF7CCB6B);
  static const marmore = Color(0xFFE9E6DF);
}

abstract final class ForgeRadii {
  static const double pill = 999;
  static const double composer = 28;
  static const double tile = 24;
  static const double card = 22;
  static const double bubble = 20;
  static const double bubbleTail = 6;
  static const double command = 14;
  static const double media = 14;
  static const double appIcon = 12;
  static const double focus = 6;
}

abstract final class ForgeSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double inset = 18;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double listRowMinHeight = 68;
  static const double touchTargetMin = 48;
  static const double approvalCtaHeight = 64;
  static const double appHeaderHeight = 58;
  static const double bubbleGutter = 14;
  static const double bubbleGap = 8;
  static const double iconButton = 44;
}

abstract final class ForgeFocus {
  static const double width = 2;
  static const double offset = 3;
}

enum ForgeDensity {
  comfortable(68, 48, 20),
  compact(44, 36, 14),
  overlay(40, 36, 12);

  const ForgeDensity(this.rowHeight, this.controlHeight, this.sectionPadding);
  final double rowHeight;
  final double controlHeight;
  final double sectionPadding;
}

abstract final class ForgeMotion {
  static const easeForge = Cubic(0.28, 0.76, 0.24, 1);
  static const easeExit = Cubic(0.4, 0, 1, 1);
  static const press = Duration(milliseconds: 190);
  static const exit = Duration(milliseconds: 140);
  static const state = Duration(milliseconds: 360);
  static const panel = Duration(milliseconds: 560);
  static const compact = Duration(milliseconds: 220);
  static const media = Duration(milliseconds: 460);
  static const copyFeedback = Duration(milliseconds: 1400);
  static const bustFps = 8;
  static const bustStep = Duration(milliseconds: 125);
  static const bustBodyTau = Duration(milliseconds: 110);
  static const double staticAzimuth = 225;
  static const double staticGlow = 0.8;
}
