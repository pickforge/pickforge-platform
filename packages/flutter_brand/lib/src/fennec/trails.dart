part of '../fennec.dart';

// Draw the far and near planes separately. Each material has a different
// lifetime, path and release point. Nothing remains after the gesture ends.
extension _Trails on _Drawing {
  double age(double start, double duration) =>
      ((gesture - start) / duration).clamp(0.0, 1.0);
  double envelope(double u) => u <= 0 || u >= 1 ? 0 : m.sin(m.pi * u);
  void streak(Path path, Color color, double width, double opacity) {
    if (opacity <= .002) return;
    final a = opacity.clamp(0.0, 1.0);
    c.drawPath(path, pen(color.withValues(alpha: a * .18), width * 4));
    c.drawPath(path, pen(color.withValues(alpha: a), width));
  }

  void glimmer(Offset point, double size, Color hue) {
    if (size < .22) return;
    halo(point, 2.6 * size, hue, .41);
    star(point.dx, point.dy, size, hue);
    star(point.dx, point.dy, size * .59, _ivory);
  }

  void trails(bool front) {
    if (gesture <= 0 || gesture >= 1) return;
    switch (id) {
      case 0:
        if (!front) sparks();
      case 1:
        if (!front) echoBands();
      case 2:
        if (!front) pixelEchoes();
      case 3:
        if (!front) aperture();
      case 4:
        blossom(front, false);
      case 5:
        if (!front) skyMap();
      case 6:
        if (!front) gilding();
      case 7:
        if (!front) lightning();
      case 8:
        if (!front) meteors();
      case 9:
        blossom(front, true);
      case 10:
        if (!front) pinwheel();
      case 11:
        if (!front) sweep();
      case 12:
        touchdown(front);
    }
  }

  void sparks() {
    for (int i = 0; i < 32; i++) {
      final u = age(.23 + (i * 37 % 57) * .007, .22 + .14 * (i % 4) / 3);
      final a = envelope(u);
      if (a == 0) continue;
      final s = i.isEven ? -1 : 1;
      final x = s * (44 + 38 * u + i * 31 % 39) + 11 * m.sin(3 * u + i);
      final y = 60 - (i * 17 % 52) - u * (58 + i % 7 * 7);
      final p = Offset(x, y);
      if (i % 5 == 0) {
        glimmer(p, a * 5, flare);
      } else {
        c.drawLine(
          p,
          p + Offset(-4 * m.cos(3 * u + i), 7 * a),
          pen((i % 3 == 0 ? flare : coat).withValues(alpha: a), 1.7 * a),
        );
      }
    }
  }

  void echoBands() {
    for (final s in _sides) {
      for (int j = 0; j < 4; j++) {
        final u = age(.10 + .118 * j + (s > 0 ? .09 : 0), .33), a = envelope(u);
        if (a == 0) continue;
        Offset wave(double v) {
          final phase = m.pi * (v * 2.5 - 3 * u + j * .37);
          final x =
              75 + 56 * u - 29 * v * v + 8 * m.sin(phase) * (1 - v.abs()) * a;
          return Offset(x * s, v * (39 + 46 * u) - 7);
        }

        final path = Path();
        for (int i = 0; i <= 72; i++) {
          final v = i / 36 - 1, p = wave(v);
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
          if (i % 6 == 0 && i > 0 && i < 72) {
            final len =
                (1 - v.abs()) * (4 + 7 * m.pow(m.cos(i * .28 - 8 * u), 2));
            c.drawLine(
              p + Offset(3 * s, 0),
              p + Offset(s * (3 + len), 0),
              pen(coat.withValues(alpha: .72 * a), 1.8),
            );
          }
        }
        streak(path, j.isEven ? flare : coat, 2.6 - 1.8 * u, a);
      }
    }
  }

  void pixelEchoes() {
    for (int j = 0; j < 42; j++) {
      final u = age(.13 + (j * 17 % 39) * .008, .28), a = envelope(u);
      if (a == 0) continue;
      final s = j.isEven ? 1 : -1;
      final y = 6.0 * ((j * 7) % 25 - 12);
      final x = s * 6.0 * (9 + ((1 - (1 - u) * (1 - u)) * (8 + j % 5)).round());
      final w = 4.0 * (1 + j % 5) * a;
      final color = j % 3 == 0 ? flare : glint;
      box(x - s * w * .5, y, w, 2.8, 0, color.withValues(alpha: .82 * a));
      box(x, y, 4, 4, 0, _ivory.withValues(alpha: a));
      if (j % 4 == 0)
        box(
          x - 6 * s,
          y + 4,
          12,
          2,
          0,
          const Color(0xffff67a7).withValues(alpha: a),
        );
    }
  }

  void aperture() {
    final u = age(.14, .70), a = envelope(u);
    if (a == 0) return;
    for (int i = 0; i < 9; i++) {
      final theta = i * 2 * m.pi / 9 + u * 2.3;
      c.save();
      c.rotate(theta);
      final r = 63 + 27 * a;
      final shard = Path()
        ..moveTo(51, 0)
        ..lineTo(r, -16 * a)
        ..lineTo(r + 8, 11 * a)
        ..lineTo(58, 22 * a)
        ..close();
      c.drawPath(
        shard,
        fill((i % 2 == 0 ? flare : coat).withValues(alpha: .23 * a)),
      );
      streak(
        Path()
          ..moveTo(r, -16 * a)
          ..lineTo(r + 8, 11 * a)
          ..lineTo(58, 22 * a),
        glint,
        1.4,
        .8 * a,
      );
      c.restore();
    }
    final v = bump(.52, .054);
    for (final s in _sides) {
      final p = Offset(78 * s, -8 * s);
      glimmer(p, 14 * v, flare);
      streak(
        Path()
          ..moveTo(40 * s, -4 * s)
          ..lineTo(132 * s, -13 * s),
        flare,
        2,
        v,
      );
    }
  }

  void blossom(bool front, bool petals) {
    for (int i = 0; i < (petals ? 20 : 14); i++) {
      final u = age(.13 + (i * 31 % 37) * .009, .44 + (i % 3) * .04);
      final a = envelope(u);
      if (a == 0) continue;
      final s = i.isEven ? 1 : -1;
      final theta = i * 2.4 + u * 2.5;
      final x = petals
          ? (68 + 56 * u) * m.cos(theta)
          : s * (26 + 86 * u) + 9 * m.sin(9 * u + i);
      final y = petals
          ? (57 + 33 * u) * m.sin(theta) + 8 * u
          : -42 - 45 * m.sin(m.pi * u) + 94 * u * u - 3 * (i % 5);
      if (front != (i % 3 == 0 && x.abs() > 55)) continue;
      c.save();
      c.translate(x, y);
      c.rotate(theta + u * m.pi);
      final k = a * (.58 + (i % 4) * .15) * (front ? 1.2 : .84);
      c.scale(k, k * (.4 + .6 * m.cos(4 * m.pi * u + i).abs()));
      final leaf = Path()
        ..moveTo(-15, 0)
        ..quadraticBezierTo(-4, petals ? -14 : -8, 10, -2)
        ..lineTo(petals ? 7 : 12, 0)
        ..lineTo(10, 2)
        ..quadraticBezierTo(-4, petals ? 13 : 9, -15, 0);
      c.drawPath(leaf, fill(i % 3 == 0 ? flare : coat));
      c.drawPath(
        Path()
          ..moveTo(-13, 0)
          ..quadraticBezierTo(0, 11, 10, 1)
          ..close(),
        fill(edge.withValues(alpha: .48)),
      );
      c.drawLine(const Offset(-12, 0), const Offset(3, -1), pen(_ivory, 1));
      c.restore();
    }
  }

  void skyMap() {
    final u = age(.12, .76), a = envelope(u);
    if (a == 0) return;
    for (int i = 0; i < 3; i++) {
      c.save();
      c.rotate((i - 1) * .64 + .3 * u);
      final oval = Rect.fromCenter(
        center: Offset.zero,
        width: 198,
        height: 125,
      );
      final p = Path()..addArc(oval, u * 3 + i * 2.03, 4.8 * a);
      streak(p, i == 1 ? flare : coat, .92, .74 * a);
      for (int j = 0; j < 4; j++) {
        final theta = u * 3 + i * 2.03 + 4.8 * a * j / 3;
        glimmer(
          Offset(99 * m.cos(theta), 62.5 * m.sin(theta)),
          (j == 3 ? 6 : 3) * a,
          glint,
        );
      }
      c.restore();
    }
  }

  void gilding() {
    for (int i = -4; i <= 4; i++) {
      final u = age(.39 + .035 * i.abs(), .37);
      final a = envelope(u);
      if (a == 0) continue;
      c.save();
      c.translate(0, 20);
      c.rotate(.32 * i);
      final y = -45 - 59 * a;
      final p = Path()
        ..moveTo(-2, 0)
        ..lineTo(-6, y + 26)
        ..lineTo(0, y)
        ..lineTo(6, y + 26)
        ..lineTo(2, 0);
      c.drawPath(p, fill(coat.withValues(alpha: .48 * a)));
      streak(
        Path()
          ..moveTo(0, -31)
          ..lineTo(0, y),
        glint,
        1.4,
        a,
      );
      glimmer(Offset(0, y - 4), 7 * a, flare);
      c.restore();
    }
  }

  void lightning() {
    for (final s in _sides) {
      for (int j = 0; j < 2; j++) {
        final u = age(.15 + j * .33 + (s > 0 ? 0.05 : 0), .29), a = envelope(u);
        if (a == 0) continue;
        final p = Path()..moveTo(s * 25, -40);
        final noise = m.Random(12 + (u * 5).floor() + j);
        for (int k = 0; k < 10; k++) {
          final x = 58 + k * 7 + (k.isEven ? 8 : -7) + noise.nextDouble() * 8;
          final y = -58 + k * 13 + noise.nextDouble() * 11;
          p.lineTo(x * s, y);
          if (k % 4 == 2)
            p
              ..lineTo((x + 16) * s, y - 17)
              ..lineTo(x * s, y);
        }
        streak(p, coat, 4 * a, a);
        streak(p, _ivory, 1.3, .92 * a);
      }
    }
  }

  void meteors() {
    for (int j = 0; j < 8; j++) {
      final u = age(.06 + .064 * j, .29 + .11 * (j % 2)), a = envelope(u);
      if (a == 0) continue;
      final x = 125 - u * 248, y = -64 + (j % 4) * 33 + u * 54;
      final p = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 26, y - 5, x + 53, y - 15);
      if (x < 79) streak(p, glint, 1.5, a);
      glimmer(Offset(x, y), 6 * a, _ivory);
    }
    final r = 82 * flick;
    c.drawCircle(Offset.zero, r, pen(coat.withValues(alpha: .65 * flick), 1.2));
  }

  void pinwheel() {
    final u = age(.13, .75), a = envelope(u);
    if (a == 0) return;
    for (int j = 0; j < 4; j++) {
      c.save();
      c.rotate(
        m.pi / 2 * j + Curves.easeInOutCubic.transform(gesture) * m.pi * 2,
      );
      final trail = Path()
        ..moveTo(88, 0)
        ..cubicTo(92, -58 * a, 18, -112 * a, -41, -83 * a)
        ..cubicTo(31, -106 * a, 78, -36 * a, 73, 1)
        ..close();
      c.drawPath(trail, fill(coat.withValues(alpha: .72 * a)));
      streak(
        Path()
          ..moveTo(89, 0)
          ..cubicTo(91, -58 * a, 18, -112 * a, -41, -83 * a),
        sun,
        1.4,
        a,
      );
      glimmer(const Offset(88, 0), 9 * a, flare);
      c.restore();
    }
  }

  void sweep() {
    final u = age(.08, .85), a = envelope(u);
    if (a == 0) return;
    final theta = -1.57 + 1.13 * m.sin(2 * m.pi * gesture) * flick;
    final r = Rect.fromCircle(center: Offset.zero, radius: 97);
    c.drawArc(r, theta - .49, .49, true, fill(coat.withValues(alpha: .25 * a)));
    for (int i = 0; i < 44; i++) {
      final b = i * m.pi / 22;
      final p = Offset(m.cos(b), m.sin(b));
      c.drawLine(
        p * 91,
        p * (i % 4 == 0 ? 98 : 94),
        pen(coat.withValues(alpha: a * .63), 1.6),
      );
      if (i % 7 == 0)
        glimmer(p * 82, 6 * a * m.pow(m.cos(b - theta), 12), glint);
    }
    streak(Path()..lineTo(97 * m.cos(theta), 97 * m.sin(theta)), flare, 2, a);
  }

  void touchdown(bool front) {
    for (final s in _sides) {
      final u = age(s < 0 ? 0.565 : .603, s < 0 ? 0.368 : .366),
          a = envelope(u);
      if (a <= 0) continue;
      if (!front) {
        // Two separate contacts. The loose pigment travels farther than
        // the dense puff and falls back under its own weight.
        for (int i = 0; i < 11; i++) {
          final delay = (i * 17 % 7) * .033;
          final v = ((u - delay) / (1 - delay)).clamp(0.0, 1.0);
          if (v <= 0) continue;
          final r = envelope(v);
          final x = s * (30 + (65 + (i * 23 % 41)) * v);
          final y = 76 - (45 + (i * 31 % 106)) * v * (1 - v);
          final drop = Offset(x, y);
          if (i % 3 == 0) {
            c.drawCircle(drop, 2.9 * r, fill(flare.withValues(alpha: r)));
          } else {
            c.drawLine(
              drop,
              drop - Offset(s * 11, 11 * (v - .5)) * r,
              pen((i.isEven ? glint : flare).withValues(alpha: r), 2 * r),
            );
          }
        }
        c.save();
        c.translate(s * (40 + 50 * (1 - (1 - u) * (1 - u))), 75 - 14 * a);
        c.scale(s * a, a);
        final curl = Path()
          ..moveTo(-40, 6)
          ..quadraticBezierTo(-27, 1, -20, -1)
          ..cubicTo(-17, -17, -3, -16, 1, -12)
          ..cubicTo(0, -27, 22, -28, 24, -15)
          ..quadraticBezierTo(39, -14, 34, -4)
          ..cubicTo(31, 5, 3, 7, -40, 6);
        c.drawPath(curl, fill(edge.withValues(alpha: .26 * a)));
        c.drawPath(
          Path()
            ..moveTo(-32, 5)
            ..cubicTo(-6, 5, 16, 2, 23, -6)
            ..quadraticBezierTo(24, 1, 10, 4)
            ..close(),
          fill(flare.withValues(alpha: .8 * a)),
        );
        c.drawPath(
          Path()
            ..moveTo(1, -12)
            ..cubicTo(1, -25, 21, -29, 24, -15),
          pen(glint.withValues(alpha: .66 * a), 1.6),
        );
        c.restore();
      } else {
        c.save();
        c.translate(s * (70 + 43 * u), 47 - 64 * a + 9 * u);
        c.rotate(s * (.07 + u * .7));
        c.scale(a);
        halo(Offset.zero, 21, flare, .32);
        path(
          contour()
            ..moveTo(-9, 6)
            ..quadraticBezierTo(-9, 0, -3, -2)
            ..quadraticBezierTo(0, -5, 3, -2)
            ..quadraticBezierTo(12, 3, 8, 9)
            ..quadraticBezierTo(6, 11, 0, 9)
            ..quadraticBezierTo(-11, 13, -9, 6),
          flare,
        );
        for (int i = 0; i < 4; i++) {
          final x = i - 1.5;
          oval(x * 6.5, -9 + 3 * x * x, 5, 7.6, glint);
        }
        c.restore();
      }
    }
  }
}
