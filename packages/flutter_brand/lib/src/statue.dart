import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'portrait.dart' show ForgeBustState;
import 'tokens.g.dart';

/// Bust render modes shared by Pickforge apps.
enum ForgeStatueRenderMode { relief, dither }

/// Maximum luminance of the dark background connected to the frame edge.
const double forgeStatueSilhouette = 0.075;

/// Directional light and forge bounce parameters for one statue frame.
@immutable
class ForgeStatueLight {
  const ForgeStatueLight({
    required this.gain,
    required this.ember,
    this.browBloom = 0,
    this.emberLift = 0,
  });

  final double gain;
  final double ember;
  final double browBloom;
  final double emberLift;

  @override
  bool operator ==(Object other) =>
      other is ForgeStatueLight &&
      (gain, ember, browBloom, emberLift) ==
          (other.gain, other.ember, other.browBloom, other.emberLift);

  @override
  int get hashCode => Object.hash(gain, ember, browBloom, emberLift);
}

/// Precomputed light-independent relief fields derived deterministically from
/// any grayscale bust pack (zero manual rigging per agent).
class ForgeStatueSurface {
  ForgeStatueSurface._({
    required this.width,
    required this.height,
    required this.luminance,
    required this.alpha,
    required this.nx,
    required this.ny,
    required this.nz,
    required this.ao,
    required this.sdfIn,
    required this.eyesNorm,
  });

  final int width;
  final int height;
  final Float32List luminance;
  final Float32List alpha;
  final Float32List nx;
  final Float32List ny;
  final Float32List nz;
  final Float32List ao;
  final Float32List sdfIn;

  /// Eye coordinates normalized into [0..1] of this framed surface.
  final List<Offset> eyesNorm;

  /// Builds a framed sculptural relief surface from raw 8-bit grayscale pixels.
  ///
  /// For square targets (`targetWidth == targetHeight`), framing preserves the
  /// full headgear silhouette above the face and softens only the bottom 14%.
  factory ForgeStatueSurface.fromGrayscale({
    required Uint8List pixels,
    required int srcWidth,
    required int srcHeight,
    required int targetWidth,
    required int targetHeight,
    List<Offset>? eyes,
  }) {
    assert(pixels.length == srcWidth * srcHeight);
    assert(srcWidth > 0 && srcHeight > 0);
    assert(targetWidth > 0 && targetHeight > 0);

    final bounds = _silhouetteBounds(pixels, srcWidth, srcHeight);
    final crop = _computeCrop(
      bounds,
      srcWidth,
      srcHeight,
      targetWidth,
      targetHeight,
    );
    final lum = _sampleBilinear(
      pixels,
      srcWidth,
      srcHeight,
      crop,
      targetWidth,
      targetHeight,
    );
    final isSquare = (targetWidth - targetHeight).abs() <= 2;
    final sdfIn = _computeInnerDistance(lum, targetWidth, targetHeight);
    final alpha = _computeAlpha(
      lum,
      sdfIn,
      targetWidth,
      targetHeight,
      isSquare,
    );
    final (nx, ny, nz) = _computeNormals(lum, targetWidth, targetHeight);
    final ao = _computeCreviceAo(lum, targetWidth, targetHeight);
    final normEyes = _mapEyes(eyes, lum, targetWidth, targetHeight, crop);

    return ForgeStatueSurface._(
      width: targetWidth,
      height: targetHeight,
      luminance: lum,
      alpha: alpha,
      nx: nx,
      ny: ny,
      nz: nz,
      ao: ao,
      sdfIn: sdfIn,
      eyesNorm: normEyes,
    );
  }
}

/// GPU-side posture, gaze, orbit and completion rig for Hybrid C + A statues.
@immutable
class ForgeStatueTransform {
  const ForgeStatueTransform({
    this.tx = 0,
    this.ty = 0,
    this.sx = 1,
    this.sy = 1,
    this.angleDeg = 0,
    this.gazeDx = 0,
    this.gazeDy = 0,
    this.eyeActive = 0,
    this.eyeSquint = 1,
    this.orbitPhase = 0.95,
    this.showOrbit = false,
    this.completionRing = 0,
  });

  static const still = ForgeStatueTransform();

  final double tx;
  final double ty;
  final double sx;
  final double sy;
  final double angleDeg;
  final double gazeDx;
  final double gazeDy;
  final double eyeActive;
  final double eyeSquint;
  final double orbitPhase;
  final bool showOrbit;
  final double completionRing;
}

/// Shared Hybrid C + A motion controller math (0 fps when idle or sleeping).
abstract final class ForgeStatueMotion {
  static const completionDuration = Duration(milliseconds: 900);
  static const errorDuration = Duration(milliseconds: 900);
  static const activationDuration = Duration(milliseconds: 850);

  /// True only when this bust should keep a ticker alive. Resting (`idle` and
  /// `sleeping`) busts return false so conversation lists run at 0 fps.
  static bool needsTick({
    required ForgeBustState state,
    required Duration age,
    required bool reduced,
    bool completing = false,
  }) {
    if (reduced) return false;
    if (completing) return age < completionDuration;
    return switch (state) {
      ForgeBustState.thinking ||
      ForgeBustState.writing ||
      ForgeBustState.needsYou => true,
      ForgeBustState.error => age < errorDuration,
      ForgeBustState.idle || ForgeBustState.sleeping => false,
    };
  }

  /// Light parameters for [state] at elapsed [timeSeconds].
  static ForgeStatueLight lightFor({
    required ForgeBustState state,
    required double timeSeconds,
    required bool reduced,
    bool completing = false,
    double completionT = 0,
  }) {
    if (completing && !reduced) {
      final p = _easeForge(completionT);
      return ForgeStatueLight(
        gain: 1.04,
        ember: math.max(0, 0.55 * (1 - p)),
        browBloom: 0.24 * math.sin(p * math.pi),
      );
    }
    return switch (state) {
      ForgeBustState.idle => const ForgeStatueLight(gain: 1.0, ember: 0),
      ForgeBustState.sleeping => const ForgeStatueLight(gain: 0.66, ember: 0),
      ForgeBustState.error => const ForgeStatueLight(gain: 0.60, ember: 0),
      ForgeBustState.needsYou => ForgeStatueLight(
        gain: 1.12,
        ember: reduced ? 0.85 : 0.84 + 0.14 * math.sin(timeSeconds * 2.6),
      ),
      ForgeBustState.thinking => ForgeStatueLight(
        gain: 1.04,
        ember: reduced ? 0.62 : 0.62 + 0.18 * math.sin(timeSeconds * 2.4),
        emberLift: reduced ? 0 : 0.22 * math.sin(timeSeconds * 1.9),
      ),
      ForgeBustState.writing => ForgeStatueLight(
        gain: 1.08,
        ember: reduced ? 0.68 : 0.68 + 0.12 * math.sin(timeSeconds * 2.8),
        emberLift: reduced ? 0 : 0.18 * math.sin(timeSeconds * 2.2),
      ),
    };
  }

  /// Evaluates the expressive Hybrid C + A posture, gaze and orbital state.
  static ForgeStatueTransform sample({
    required ForgeBustState state,
    required Duration age,
    required Duration time,
    required bool reduced,
    bool completing = false,
    bool hasAttentionCue = false,
  }) {
    if (reduced) {
      return _reducedTransform(state, hasAttentionCue);
    }
    final ageSec = age.inMicroseconds / 1e6;
    final tSec = time.inMicroseconds / 1e6;
    if (completing) {
      final u = (ageSec / (completionDuration.inMicroseconds / 1e6)).clamp(
        0.0,
        1.0,
      );
      return _completionTransform(u);
    }
    return switch (state) {
      ForgeBustState.idle => ForgeStatueTransform.still,
      ForgeBustState.sleeping => const ForgeStatueTransform(
        ty: 0.025,
        sx: 0.98,
        sy: 0.98,
        angleDeg: 3.2,
      ),
      ForgeBustState.error => _errorTransform(ageSec),
      ForgeBustState.needsYou => _needsYouTransform(
        ageSec,
        tSec,
        hasAttentionCue,
      ),
      ForgeBustState.thinking ||
      ForgeBustState.writing => _workingTransform(tSec),
    };
  }

  static ForgeStatueTransform _reducedTransform(
    ForgeBustState state,
    bool hasAttentionCue,
  ) {
    final working =
        state == ForgeBustState.thinking || state == ForgeBustState.writing;
    final alert = state == ForgeBustState.needsYou;
    return ForgeStatueTransform(
      gazeDx: alert && hasAttentionCue ? 0.015 : 0,
      eyeActive: working || alert ? 0.68 : 0,
      orbitPhase: 0.95,
      showOrbit: working,
    );
  }

  static ForgeStatueTransform _needsYouTransform(
    double ageSec,
    double tSec,
    bool hasAttentionCue,
  ) {
    final u = (ageSec / (activationDuration.inMicroseconds / 1e6)).clamp(
      0.0,
      1.0,
    );
    final leanTarget = hasAttentionCue ? 5.2 : 3.2;
    if (u < 0.24) {
      final k = _easeForge(u / 0.24);
      return ForgeStatueTransform(
        ty: 0.032 * k,
        sx: 1 + 0.065 * k,
        sy: 1 - 0.072 * k,
        angleDeg: -2.4 * k,
        gazeDx: (hasAttentionCue ? 0.012 : 0.005) * k,
        eyeActive: 0.5 * k,
      );
    }
    if (u < 0.68) {
      final k = _easeForge((u - 0.24) / 0.44);
      return ForgeStatueTransform(
        tx: (hasAttentionCue ? 0.022 : 0) * k,
        ty: 0.032 - 0.074 * k,
        sx: 1.065 - 0.10 * k,
        sy: 0.928 + 0.132 * k,
        angleDeg: -2.4 + (leanTarget + 2.4) * k,
        gazeDx: (hasAttentionCue ? 0.022 : 0.010) * k,
        gazeDy: (hasAttentionCue ? 0.010 : -0.005) * k,
        eyeActive: 0.92,
        eyeSquint: 1 + 0.24 * math.sin(k * math.pi),
      );
    }
    final settle = _easeForge((u - 0.68) / 0.32);
    final breath = 0.008 * math.sin(tSec * 2.2);
    return ForgeStatueTransform(
      tx: (hasAttentionCue ? 0.022 : 0) * (1 - 0.35 * settle),
      ty: -0.042 + 0.012 * settle + breath,
      sx: 0.965 + 0.055 * settle,
      sy: 1.06 - 0.025 * settle,
      angleDeg: leanTarget * (1 - 0.2 * settle),
      gazeDx: hasAttentionCue ? 0.020 : 0.008,
      gazeDy: hasAttentionCue ? 0.009 : -0.004,
      eyeActive: 0.90,
      eyeSquint: 1.12,
    );
  }

  static ForgeStatueTransform _workingTransform(double tSec) {
    final wave = math.sin(tSec * 2.5);
    return ForgeStatueTransform(
      ty: -0.020 * math.sin(tSec * 2.5 + 0.6),
      sx: 1 + 0.018 * wave,
      sy: 1 - 0.018 * wave,
      angleDeg: -3.8 + 3.4 * wave,
      gazeDx: 0.016 * math.sin(tSec * 2.7),
      gazeDy: 0.007 + 0.004 * math.cos(tSec * 1.9),
      eyeActive: 0.78,
      eyeSquint: 0.80,
      orbitPhase: tSec * 3.0,
      showOrbit: true,
    );
  }

  static ForgeStatueTransform _completionTransform(double u) {
    final blink = 1 - 0.70 * math.exp(-math.pow(u - 0.38, 2) / 0.016);
    if (u < 0.22) {
      final k = _easeForge(u / 0.22);
      return ForgeStatueTransform(
        ty: 0.028 * k,
        sx: 1 + 0.055 * k,
        sy: 1 - 0.06 * k,
        eyeActive: 0.85,
        eyeSquint: blink,
        completionRing: u,
      );
    }
    if (u < 0.62) {
      final k = _easeForge((u - 0.22) / 0.40);
      return ForgeStatueTransform(
        ty: 0.028 - 0.078 * k,
        sx: 1.055 - 0.085 * k,
        sy: 0.94 + 0.13 * k,
        angleDeg: -2.6 * math.sin(k * math.pi),
        gazeDy: -0.006 * math.sin(k * math.pi),
        eyeActive: 0.85 * (1 - 0.4 * k),
        eyeSquint: 1.10 * blink,
        completionRing: u,
      );
    }
    final k = _easeForge((u - 0.62) / 0.38);
    return ForgeStatueTransform(
      ty: -0.050 * (1 - k),
      sx: 0.97 + 0.03 * k,
      sy: 1.07 - 0.07 * k,
      eyeActive: 0.50 * (1 - k),
      completionRing: u < 0.92 ? u : 0,
    );
  }

  static ForgeStatueTransform _errorTransform(double ageSec) {
    final shake = ageSec < 0.9
        ? 0.045 * math.sin(ageSec * 20) * math.exp(-ageSec * 5)
        : 0.0;
    return ForgeStatueTransform(
      tx: shake,
      ty: 0.022,
      sx: 0.99,
      sy: 0.99,
      angleDeg: 2.0,
    );
  }
}

class _ReliefPalette {
  _ReliefPalette(Color marble, Color ember)
    : mR = marble.r * 255.0,
      mG = marble.g * 255.0,
      mB = marble.b * 255.0,
      eR = ember.r * 255.0,
      eG = ember.g * 255.0,
      eB = ember.b * 255.0;

  final double mR, mG, mB, eR, eG, eB;
  late final double cDarkR = 38.0 + (mR - 233.0) * 0.08;
  late final double cDarkG = 35.0 + (mG - 230.0) * 0.08;
  late final double cDarkB = 35.0 + (mB - 223.0) * 0.08;
  late final double cMidR = mR * 0.66;
  late final double cMidG = mG * 0.64;
  late final double cMidB = mB * 0.63;
  late final double cSpecR = math.min(255.0, mR + 18.0);
  late final double cSpecG = math.min(255.0, mG + 18.0);
  late final double cSpecB = math.min(255.0, mB + 18.0);
  late final double hotR = math.min(255.0, eR + (255.0 - eR) * 0.45);
  late final double hotG = math.min(
    255.0,
    eG + (210.0 - eG).clamp(0.0, 255.0) * 0.45,
  );
  late final double hotB = math.min(
    255.0,
    eB + (150.0 - eB).clamp(0.0, 255.0) * 0.45,
  );
}

/// Rasterizes one shaded Hybrid C + A Carrara marble frame into RGBA8888 bytes.
///
/// Called only on pose or quantized forge-light changes; resting states cache
/// one frame permanently at 0 fps.
Uint8List renderForgeStatueReliefRgba({
  required ForgeStatueSurface surface,
  required ForgeStatueLight light,
  required Color marble,
  required Color ember,
}) {
  final w = surface.width;
  final h = surface.height;
  final out = Uint8List(w * h * 4);
  final pal = _ReliefPalette(marble, ember);
  final hasEmber = light.ember > 0.02;
  final edgeSpan = math.max(2.0, w * 0.055);
  final elLen = math.sqrt(
    0.82 * 0.82 + math.pow(0.42 - light.emberLift, 2) + 0.38 * 0.38,
  );
  final el = (0.82 / elLen, (0.42 - light.emberLift) / elLen, 0.38 / elLen);

  var offset = 0;
  for (var y = 0; y < h; y++) {
    final yn = y / h;
    for (var x = 0; x < w; x++) {
      final idx = y * w + x;
      final a = surface.alpha[idx];
      if (a > 0.004) {
        final (r, g, b) = _shadeReliefPixel(
          surface,
          idx,
          yn,
          light,
          pal,
          hasEmber ? (el.$1, el.$2, el.$3, edgeSpan) : null,
        );
        // Flutter decodes PixelFormat.rgba8888 as premultiplied alpha.
        final aByte = (a * 255.0).round().clamp(0, 255);
        out[offset] = (r * a).round().clamp(0, aByte);
        out[offset + 1] = (g * a).round().clamp(0, aByte);
        out[offset + 2] = (b * a).round().clamp(0, aByte);
        out[offset + 3] = aByte;
      }
      offset += 4;
    }
  }
  return out;
}

(double, double, double) _shadeReliefPixel(
  ForgeStatueSurface surface,
  int idx,
  double yn,
  ForgeStatueLight light,
  _ReliefPalette pal,
  (double, double, double, double)? emberLight,
) {
  final nx = surface.nx[idx];
  final ny = surface.ny[idx];
  final nz = surface.nz[idx];
  final ndotl = (nx * -0.52 + ny * -0.58 + nz * 0.63).clamp(0.0, 1.0);
  final ndoth = (nx * -0.28 + ny * -0.32 + nz * 0.90).clamp(0.0, 1.0);
  final spec = math.pow(ndoth, 10).toDouble();
  final lumS = (surface.luminance[idx] * 1.06).clamp(0.0, 1.0);
  final tone =
      (lumS * (0.48 + 0.68 * ndotl) * surface.ao[idx] * light.gain +
              spec * 0.20 +
              light.browBloom * lumS)
          .clamp(0.0, 1.05);

  final t1 = (tone * 1.8).clamp(0.0, 1.0);
  final t2 = ((tone - 0.52) / 0.48).clamp(0.0, 1.0);
  var r = (pal.cDarkR * (1 - t1) + pal.cMidR * t1) * (1 - t2) + pal.mR * t2;
  var g = (pal.cDarkG * (1 - t1) + pal.cMidG * t1) * (1 - t2) + pal.mG * t2;
  var b = (pal.cDarkB * (1 - t1) + pal.cMidB * t1) * (1 - t2) + pal.mB * t2;

  final fresnel = math.pow((1 - nz).clamp(0.0, 1.0), 1.8).toDouble();
  final rimMix = (fresnel * (-nx * 0.8 - ny * 0.4 + 0.2).clamp(0.0, 1.0) * 0.44)
      .clamp(0.0, 0.44);
  final hiMix = ((spec * 0.62).clamp(0.0, 0.65) + rimMix).clamp(0.0, 0.72);
  r += (pal.cSpecR - r) * hiMix;
  g += (pal.cSpecG - g) * hiMix;
  b += (pal.cSpecB - b) * hiMix;

  if (emberLight == null) return (r, g, b);
  final (elX, elY, elZ, edgeSpan) = emberLight;
  final eDot = math
      .pow((nx * elX + ny * elY + nz * elZ).clamp(0.0, 1.0), 1.45)
      .toDouble();
  final eEdge = math.exp(-surface.sdfIn[idx] / edgeSpan);
  final bounce =
      (eDot *
              (0.28 + 1.05 * eEdge) *
              (0.52 + 0.48 * (1 - lumS)) *
              (0.55 + 0.55 * yn) *
              light.ember *
              1.28)
          .clamp(0.0, 1.0);
  if (bounce <= 0.005) return (r, g, b);
  final hot = (bounce * eEdge * 1.4).clamp(0.0, 1.0);
  final fR = pal.eR * (1 - hot) + pal.hotR * hot;
  final fG = pal.eG * (1 - hot) + pal.hotG * hot;
  final fB = pal.eB * (1 - hot) + pal.hotB * hot;
  return (
    r * (1 - bounce * 0.38) + fR * bounce * 0.86,
    g * (1 - bounce * 0.38) + fG * bounce * 0.86,
    b * (1 - bounce * 0.38) + fB * bounce * 0.86,
  );
}

/// Paints the pedestal shadow and the back pass of the orbital ember ribbon.
void paintForgeStatueBackdrop(
  Canvas canvas,
  Size size,
  ForgeStatueTransform motion,
  Color ember, {
  required bool reduced,
}) {
  final shadowRect = Rect.fromCenter(
    center: Offset(size.width * 0.5, size.height * 0.92),
    width: size.width * 0.76,
    height: size.height * 0.22,
  );
  final shadowPaint = Paint()
    ..shader = ui.Gradient.radial(
      shadowRect.center,
      shadowRect.width * 0.5,
      const [Color(0x78080809), Color(0x00080809)],
    );
  canvas.drawOval(shadowRect, shadowPaint);

  if (motion.showOrbit) {
    _paintOrbitHalf(
      canvas,
      size,
      motion.orbitPhase,
      ember,
      front: false,
      reduced: reduced,
    );
  }
}

/// Paints the 2.5D gaze catchlight inside the bust's local body transform so
/// catchlights stay locked to the eye sockets during tilts and squash/pop.
void paintForgeStatueGaze(
  Canvas canvas,
  Size size,
  List<Offset> eyesNorm,
  ForgeStatueTransform motion,
) {
  if (motion.eyeActive > 0.05 && eyesNorm.isNotEmpty) {
    _paintGaze(canvas, size, eyesNorm, motion);
  }
}

/// Paints the front pass of the orbital ember ribbon and the one-shot
/// completion marble ring.
void paintForgeStatueForeground(
  Canvas canvas,
  Size size,
  List<Offset> eyesNorm,
  ForgeStatueTransform motion,
  Color ember, {
  required bool reduced,
  bool includeGaze = true,
}) {
  if (includeGaze) paintForgeStatueGaze(canvas, size, eyesNorm, motion);
  if (motion.showOrbit) {
    _paintOrbitHalf(
      canvas,
      size,
      motion.orbitPhase,
      ember,
      front: true,
      reduced: reduced,
    );
  }
  if (!reduced && motion.completionRing > 0 && motion.completionRing < 0.92) {
    final p = _easeForge(motion.completionRing);
    final radius = math.min(size.width, size.height) * (0.34 + 0.14 * p);
    final alpha = (0.72 * math.pow(1 - p, 1.3)).clamp(0.0, 1.0);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, size.width * 0.02 * (1 - 0.45 * p))
      ..color = ForgeColors.marble.withValues(alpha: alpha);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.52),
      radius,
      paint,
    );
  }
}

void _paintGaze(
  Canvas canvas,
  Size size,
  List<Offset> eyesNorm,
  ForgeStatueTransform motion,
) {
  // Keep a visible point in small avatars without covering the carved eyes
  // when an approval portrait grows to several hundred logical pixels.
  final delta = eyesNorm.last - eyesNorm.first;
  final spacing = Offset(
    delta.dx * size.width,
    delta.dy * size.height,
  ).distance;
  final rx = (spacing * 0.065).clamp(0.9, 1.75);
  final ry = rx * motion.eyeSquint.clamp(0.30, 1.0);
  final sockPaint = Paint()
    ..color = const Color(0xFF221F23)
        .withValues(alpha: (0.26 * motion.eyeActive).clamp(0.0, 1.0));
  final spotPaint = Paint()
    ..color = const Color(0xFFFCF9F3)
        .withValues(alpha: (0.60 * motion.eyeActive).clamp(0.0, 1.0));
  for (final eye in eyesNorm) {
    final base = Offset(eye.dx * size.width, eye.dy * size.height);
    final shifted = Offset(
      base.dx + motion.gazeDx * size.width,
      base.dy + motion.gazeDy * size.height,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.lerp(base, shifted, 0.35)!,
        width: rx * 3.1,
        height: ry * 2.5,
      ),
      sockPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: shifted, width: rx * 1.9, height: ry * 1.65),
      spotPaint,
    );
  }
}

// Offset both edges along the ellipse normal so the ribbon keeps its
// thickness even at the tight turns beside the shoulders.
(List<Offset>, List<Offset>) _orbitEdges(
  Size radii,
  double width,
  double tail,
  double arc,
  double start,
  double end,
) {
  final rx = radii.width;
  final ry = radii.height;
  final steps = ((end - start) * 14).ceil();
  final outer = <Offset>[];
  final inner = <Offset>[];
  for (var i = 0; i <= steps; i++) {
    final angle = start + (end - start) * i / steps;
    final x = math.cos(angle);
    final y = math.sin(angle);
    final point = Offset(rx * x, ry * y);
    final normal = Offset(ry * x, rx * y);
    final t = (angle - tail) / arc;
    final offset = normal * (width * (0.12 + 0.38 * t) / normal.distance);
    outer.add(point + offset);
    inner.add(point - offset);
  }
  return (outer, inner);
}

void _paintOrbitHalf(
  Canvas canvas,
  Size size,
  double phase,
  Color ember, {
  required bool front,
  required bool reduced,
}) {
  final arc = reduced ? 1.85 : 3.0;
  final opacity = reduced ? 0.72 : 0.96;
  final tail = phase - arc;
  // The ribbon spans less than half a turn. Split exactly at the depth
  // crossing so the two passes share a cross-section as the head moves.
  final halfTurn = (phase / math.pi).floor();
  final crossing = halfTurn * math.pi;
  final hasHead = halfTurn.isEven == front;
  final start = hasHead ? math.max(tail, crossing) : tail;
  final end = hasHead ? phase : crossing;
  if (end < start || size.isEmpty) return;

  final rx = size.width * 0.45;
  final ry = size.height * 0.17;
  final width = math.max(1.35, size.width * 0.033);
  canvas.save();
  canvas.translate(size.width * 0.5, size.height * 0.58);
  canvas.rotate(-0.314);

  if (end > start) {
    // Move the sweep seam outside the ribbon. Both halves use the same
    // elliptical gradient, with one fill per layer and no overlapping caps.
    final transform = Matrix4.diagonal3Values(rx, ry, 1)..rotateZ(tail - 0.5);
    final (outer, inner) = _orbitEdges(
      Size(rx, ry),
      width,
      tail,
      arc,
      start,
      end,
    );
    final ribbon = Path()..addPolygon([...outer, ...inner.reversed], true);
    ui.Shader fade(Color color, double opacity) => ui.Gradient.sweep(
      Offset.zero,
      [
        color.withValues(alpha: 0.07 * opacity),
        color.withValues(alpha: 0.42 * opacity),
        color.withValues(alpha: opacity),
      ],
      const [0, 0.5, 1],
      TileMode.clamp,
      0.5,
      0.5 + arc,
      transform.storage,
    );
    if (front) {
      canvas.drawPath(
        Path()
          ..addPolygon(outer, false)
          ..addPolygon(inner, false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.6, size.width * 0.006)
          ..shader = fade(const Color(0xFF161518), opacity * 0.54),
      );
    }
    canvas.drawPath(ribbon, Paint()..shader = fade(ember, opacity));
  }
  if (hasHead) {
    canvas.drawCircle(
      Offset(rx * math.cos(phase), ry * math.sin(phase)),
      math.max(1.5, width * 0.79),
      Paint()
        ..color = const Color(0xFFFFE0B9)
            .withValues(alpha: reduced ? 0.80 : 0.96),
    );
  }
  canvas.restore();
}

double _easeForge(double t) {
  final c = t.clamp(0.0, 1.0);
  return 1 - math.pow(1 - c, 3.2).toDouble();
}

Rect _silhouetteBounds(Uint8List pixels, int w, int h) {
  final thr = (forgeStatueSilhouette * 255).round();
  var minX = w;
  var minY = h;
  var maxX = 0;
  var maxY = 0;
  for (var y = 0; y < h; y++) {
    final row = y * w;
    for (var x = 0; x < w; x++) {
      if (pixels[row + x] <= thr) continue;
      minX = math.min(minX, x);
      maxX = math.max(maxX, x);
      minY = math.min(minY, y);
      maxY = math.max(maxY, y);
    }
  }
  if (maxX <= minX || maxY <= minY) {
    return Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
  }
  return Rect.fromLTRB(
    minX.toDouble(),
    minY.toDouble(),
    maxX + 1.0,
    maxY + 1.0,
  );
}

Rect _computeCrop(Rect bounds, int sw, int sh, int tw, int th) {
  if ((tw - th).abs() <= 2) {
    final side = math.min(
      sw.toDouble(),
      math.max(bounds.width * 1.05, bounds.height * 0.80),
    );
    final cx = bounds.center.dx;
    final left = (cx - side * 0.5)
        .clamp(0.0, math.max(0.0, sw - side))
        .toDouble();
    final top = (bounds.top - side * 0.055)
        .clamp(0.0, math.max(0.0, sh - side))
        .toDouble();
    return Rect.fromLTWH(left, top, side, side);
  }
  final aspect = tw / th;
  final padX = (sw - bounds.width) * 0.16;
  final padY = (sh - bounds.height) * 0.10;
  final baseL = math.max(0.0, bounds.left - padX);
  final baseT = math.max(0.0, bounds.top - padY);
  final baseR = math.min(sw.toDouble(), bounds.right + padX);
  final baseB = math.min(sh.toDouble(), bounds.bottom + padY);
  var cw = baseR - baseL;
  var ch = baseB - baseT;
  if (cw / ch < aspect) {
    cw = ch * aspect;
  } else {
    ch = cw / aspect;
  }
  final cx = (baseL + baseR) * 0.5;
  final cy = (baseT + baseB) * 0.5;
  return Rect.fromLTWH(cx - cw * 0.5, cy - ch * 0.5, cw, ch);
}

Float32List _sampleBilinear(
  Uint8List pixels,
  int sw,
  int sh,
  Rect crop,
  int tw,
  int th,
) {
  final out = Float32List(tw * th);
  for (var y = 0; y < th; y++) {
    final sy = crop.top + (y + 0.5) * crop.height / th - 0.5;
    final y0 = sy.floor();
    final fy = sy - y0;
    final y1 = y0 + 1;
    for (var x = 0; x < tw; x++) {
      final sx = crop.left + (x + 0.5) * crop.width / tw - 0.5;
      final x0 = sx.floor();
      final fx = sx - x0;
      final x1 = x0 + 1;
      final v00 = _readPx(pixels, sw, sh, x0, y0);
      final v10 = _readPx(pixels, sw, sh, x1, y0);
      final v01 = _readPx(pixels, sw, sh, x0, y1);
      final v11 = _readPx(pixels, sw, sh, x1, y1);
      final top = v00 + (v10 - v00) * fx;
      final bot = v01 + (v11 - v01) * fx;
      out[y * tw + x] = (top + (bot - top) * fy) / 255.0;
    }
  }
  return out;
}

double _readPx(Uint8List pixels, int sw, int sh, int x, int y) {
  if (x < 0 || x >= sw || y < 0 || y >= sh) return 0;
  return pixels[y * sw + x].toDouble();
}

Float32List _computeInnerDistance(Float32List lum, int w, int h) {
  // Only the exterior seeds the distance field. Enclosed shadows keep
  // their original luminance and never acquire a transparent rim.
  final dist = Float32List(lum.length)
    ..fillRange(0, lum.length, (w + h).toDouble());
  final queue = Uint32List(lum.length);
  var count = 0;
  void visit(int i) {
    if (dist[i] == 0 || lum[i] > forgeStatueSilhouette) return;
    dist[i] = 0;
    queue[count++] = i;
  }

  for (var x = 0; x < w; x++) {
    visit(x);
    visit(lum.length - w + x);
  }
  for (var y = 1; y < h - 1; y++) {
    visit(y * w);
    visit(y * w + w - 1);
  }
  for (var head = 0; head < count; head++) {
    final i = queue[head];
    final x = i % w;
    if (x > 0) visit(i - 1);
    if (x + 1 < w) visit(i + 1);
    if (i >= w) visit(i - w);
    if (i + w < lum.length) visit(i + w);
  }
  _distancePassForward(dist, w, h);
  _distancePassBackward(dist, w, h);
  return dist;
}

double _distAt(Float32List dist, int w, int h, int x, int y, double add) {
  if (x < 0 || x >= w || y < 0 || y >= h) return double.infinity;
  return dist[y * w + x] + add;
}

void _distancePassForward(Float32List dist, int w, int h) {
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      var d = dist[i];
      if (d == 0) continue;
      d = math.min(d, _distAt(dist, w, h, x - 1, y, 1));
      d = math.min(d, _distAt(dist, w, h, x, y - 1, 1));
      d = math.min(d, _distAt(dist, w, h, x - 1, y - 1, 1.414));
      d = math.min(d, _distAt(dist, w, h, x + 1, y - 1, 1.414));
      dist[i] = d;
    }
  }
}

void _distancePassBackward(Float32List dist, int w, int h) {
  for (var y = h - 1; y >= 0; y--) {
    for (var x = w - 1; x >= 0; x--) {
      final i = y * w + x;
      var d = dist[i];
      if (d == 0) continue;
      d = math.min(d, _distAt(dist, w, h, x + 1, y, 1));
      d = math.min(d, _distAt(dist, w, h, x, y + 1, 1));
      d = math.min(d, _distAt(dist, w, h, x + 1, y + 1, 1.414));
      d = math.min(d, _distAt(dist, w, h, x - 1, y + 1, 1.414));
      dist[i] = d;
    }
  }
}

Float32List _computeAlpha(
  Float32List lum,
  Float32List sdfIn,
  int w,
  int h,
  bool isSquare,
) {
  final alpha = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    final yn = y / h;
    var taper = 1.0;
    if (isSquare) {
      final f = ((1 - yn) / 0.14).clamp(0.0, 1.0);
      taper = f * f * (3 - 2 * f);
    }
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final edge = ((lum[i] - forgeStatueSilhouette) / 0.055).clamp(0.0, 1.0);
      final inner = sdfIn[i] > 1.2 ? 1.0 : edge;
      alpha[i] = inner * taper;
    }
  }
  return alpha;
}

(Float32List, Float32List, Float32List) _computeNormals(
  Float32List lum,
  int w,
  int h,
) {
  final nx = Float32List(w * h);
  final ny = Float32List(w * h);
  final nz = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = math.max(0, y - 1);
    final y1 = math.min(h - 1, y + 1);
    for (var x = 0; x < w; x++) {
      final x0 = math.max(0, x - 1);
      final x1 = math.min(w - 1, x + 1);
      final gx = lum[y * w + x1] - lum[y * w + x0];
      final gy = lum[y1 * w + x] - lum[y0 * w + x];
      final vx = -gx * 3.0;
      final vy = -gy * 3.0;
      const vz = 1.0;
      final inv = 1.0 / math.sqrt(vx * vx + vy * vy + vz * vz);
      final i = y * w + x;
      nx[i] = vx * inv;
      ny[i] = vy * inv;
      nz[i] = vz * inv;
    }
  }
  return (nx, ny, nz);
}

Float32List _computeCreviceAo(Float32List lum, int w, int h) {
  final ao = Float32List(w * h);
  final step = math.max(1, (w / 24).round());
  for (var y = 0; y < h; y++) {
    final ym = math.max(0, y - step);
    final yp = math.min(h - 1, y + step);
    for (var x = 0; x < w; x++) {
      final xm = math.max(0, x - step);
      final xp = math.min(w - 1, x + step);
      final i = y * w + x;
      final local =
          (lum[ym * w + x] +
              lum[yp * w + x] +
              lum[y * w + xm] +
              lum[y * w + xp]) *
          0.25;
      ao[i] = (1.0 - math.max(0.0, local - lum[i]) * 2.0).clamp(0.32, 1.0);
    }
  }
  return ao;
}

List<Offset> _mapEyes(
  List<Offset>? eyes,
  Float32List lum,
  int w,
  int h,
  Rect crop,
) {
  if (eyes == null || eyes.isEmpty) return const [];
  final mapped = <Offset>[];
  for (final e in eyes) {
    final nx = (e.dx - crop.left) / crop.width;
    final ny = (e.dy - crop.top) / crop.height;
    if (nx < 0.08 || nx > 0.92 || ny < 0.08 || ny > 0.85) continue;
    final refined = _snapToEyeSocket(lum, w, h, nx, ny);
    if (refined != null) mapped.add(refined);
  }
  return mapped.length == eyes.length ? mapped : const [];
}

Offset? _snapToEyeSocket(Float32List lum, int w, int h, double nx, double ny) {
  final cx = (nx * w).round().clamp(1, w - 2);
  final cy = (ny * h).round().clamp(1, h - 2);
  if (lum[cy * w + cx] <= forgeStatueSilhouette) return null;
  final radX = math.max(1, (w * 0.06).round());
  final radY = math.max(1, (h * 0.06).round());
  var bestX = cx;
  var bestY = cy;
  var bestScore = double.infinity;
  for (var y = math.max(1, cy - radY); y <= math.min(h - 2, cy + radY); y++) {
    for (var x = math.max(1, cx - radX); x <= math.min(w - 2, cx + radX); x++) {
      final l = lum[y * w + x];
      if (l <= forgeStatueSilhouette * 1.4) continue;
      final dx = (x - cx) / radX;
      final dy = (y - cy) / radY;
      final dist = math.sqrt(dx * dx + dy * dy);
      final score = l + dist * 0.14;
      if (score < bestScore) {
        bestScore = score;
        bestX = x;
        bestY = y;
      }
    }
  }
  return Offset((bestX + 0.5) / w, (bestY + 0.5) / h);
}
