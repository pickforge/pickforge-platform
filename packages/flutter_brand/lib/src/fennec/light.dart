part of '../fennec.dart';

// Dry pigment is stable in local coordinates. Batch the brush marks into
// four paths instead of generating random speckles on each animation tick.
class _BrushMarks {
  static final layers = List.generate(4, (layer) {
    final random = m.Random(171 + layer);
    final marks = Path();
    for (int i = 0; i < 260; i++) {
      final x = random.nextDouble() * 202 - 101;
      final y = random.nextDouble() * 183 - 92;
      final length = 1 + random.nextDouble() * (layer < 2 ? 11 : 5);
      final slope = layer < 2 ? -.52 : .31;
      marks
        ..moveTo(x, y)
        ..lineTo(x + length, y + slope * length)
        ..lineTo(
          x + .25 * length,
          y + slope * .25 * length + .35 + random.nextDouble() * 1.15,
        )
        ..close();
    }
    return marks;
  });
}

extension _Light on _Drawing {
  Color get twilight => Color.lerp(const Color(0xff1f1c4f), coat, .20)!;
  Color get sun => Color.lerp(flare, _ivory, .46)!;
  double get flash => bump(impact, .077);
  void halo(Offset center, double radius, Color color, double alpha) {
    if (alpha < .003 || radius < .1) return;
    final r = Rect.fromCircle(center: center, radius: radius);
    c.drawOval(
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha.clamp(0, 1)),
            color.withValues(alpha: alpha * .32),
            color.withValues(alpha: 0),
          ],
          stops: const [0, .44, 1],
        ).createShader(r),
    );
  }

  void facets(Path path, Rect b, bool mask) {
    c.save();
    c.clipPath(path, doAntiAlias: true);
    c.translate(b.left, b.top);
    c.scale(b.width / 100, b.height / 100);
    final dx = 26 * yaw;
    final plane = Path()
      ..moveTo(-3, 82)
      ..lineTo(24 + dx, 74)
      ..lineTo(17 + dx, 79)
      ..lineTo(53 + dx, 65)
      ..lineTo(49 + dx, 69)
      ..lineTo(97, 32 + pitch * 18)
      ..lineTo(105, 90)
      ..lineTo(99, 105)
      ..lineTo(0, 104)
      ..close();
    c.drawPath(plane, fill(twilight.withValues(alpha: mask ? 0.18 : .32)));
    final bevel = Path()
      ..moveTo(-1, 40)
      ..lineTo(1, 5)
      ..lineTo(80 + dx, -6)
      ..lineTo(34 + dx, 13)
      ..lineTo(43 + dx, 8)
      ..lineTo(13 + dx, 25)
      ..lineTo(21 + dx, 18)
      ..close();
    c.drawPath(bevel, fill(sun.withValues(alpha: mask ? 0.08 : .30)));
    // A narrow streak of reflected light sweeps across turning surfaces.
    final x = 37 + 65 * yaw;
    final reflection = Path()
      ..moveTo(x, -3)
      ..lineTo(x + 13, -3)
      ..lineTo(x - 12, 20)
      ..lineTo(x - 5, 12)
      ..lineTo(x - 28, 26)
      ..close();
    c.drawPath(reflection, fill(sun.withValues(alpha: mask ? 0.09 : .36)));
    c.restore();
  }

  void pigment(Path path, Color color) {
    final b = path.getBounds();
    final w = b.width, h = b.height;
    if (w < 1 || h < 1) return c.drawPath(path, fill(color));
    if (color == lamp && lamp != _black) {
      halo(b.center, b.longestSide * 1.08, flare, .29 + .15 * flash);
    }
    if ((id == 2 && b.longestSide < 16) ||
        b.longestSide < 12 ||
        b.shortestSide < 4) {
      c.drawPath(path, fill(color));
      return;
    }
    final mask = color == ink;
    final light = Color.lerp(color, mask ? coat : sun, mask ? 0.26 : .55)!;
    final shadow = Color.lerp(color, twilight, mask ? 0.45 : .52)!;
    final mid = Color.lerp(color, shadow, .32)!;
    final shift = .53 * yaw + .19 * pitch;
    final key = Alignment(-.58 + shift, -.72 + pitch);
    final surface = Paint()
      ..shader = RadialGradient(
        center: key,
        radius: 1.27,
        colors: [
          light,
          Color.lerp(light, color, .69)!,
          color,
          mid,
          shadow,
          Color.lerp(shadow, flare, .25)!,
        ],
        stops: const [0, .22, .50, .535, .84, 1],
      ).createShader(b);
    c.drawPath(path, surface);
    if (w < 17 || h < 14) return;
    facets(path, b, mask);
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = m.min(1.7, w * .022)
      ..shader = LinearGradient(
        begin: key,
        end: Alignment(.75, .91),
        colors: [
          sun.withValues(alpha: mask ? 0.52 : .93),
          color.withValues(alpha: 0),
          shadow.withValues(alpha: .11),
          flare.withValues(alpha: .70),
        ],
        stops: const [0, .34, .65, 1],
      ).createShader(b);
    c.drawPath(path, edgePaint);
  }

  void glaze() {
    final brush = Paint()..blendMode = BlendMode.srcATop;
    for (int j = 0; j < 4; j++) {
      brush.color = (j.isEven ? _ivory : twilight).withValues(
        alpha: j < 2 ? 0.123 : .16,
      );
      c.drawPath(_BrushMarks.layers[j], brush);
    }
    const rect = Rect.fromLTRB(-150, -128, 150, 128);
    final highlight = Rect.fromCircle(
      center: Offset(88 * yaw - 29, 24 * pitch - 77),
      radius: 113,
    );
    brush
      ..color = Colors.white
      ..shader = RadialGradient(
        colors: [
          sun.withValues(alpha: .18 + .21 * flash),
          flare.withValues(alpha: .06),
          flare.withValues(alpha: 0),
        ],
      ).createShader(highlight);
    c.drawRect(rect, brush);
    if (flash > .002) {
      final src = Rect.fromCircle(
        center: Offset((gesture - impact) * 510, 68),
        radius: 81,
      );
      brush.shader = RadialGradient(
        colors: [
          flare.withValues(alpha: .47 * flash),
          coat.withValues(alpha: 0),
        ],
      ).createShader(src);
      c.drawRect(rect, brush);
    }
  }

  void atmosphere() {
    final bottom = bump(id == 12 ? 0.61 : .71, .085);
    final a = Offset(18 * yaw, -5 - 17 * flick);
    halo(a, 102, coat, .076 + .20 * flick + .24 * flash);
    halo(a + const Offset(-38, -22), 69, flare, .038 + .10 * flash);
    c.save();
    c.translate(0, 82);
    c.scale(1, .12);
    halo(Offset.zero, 72 - 23 * flick + 13 * bottom, Colors.black, .60);
    halo(Offset.zero, 48 + 28 * bottom, coat, .14 + .42 * bottom);
    c.restore();
  }
}
