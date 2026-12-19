part of '../fennec.dart';

// The same geometry is used for the picker, the compact mark and the stage.
class _Drawing {
  _Drawing(
    this.id,
    this.coat,
    this.detail,
    this.t,
    this.gesture,
    this.weights,
    this.compact,
  );
  final int id;
  final Color coat, detail;
  final bool compact;
  bool get lit => !compact;
  final double t, gesture;
  final List<double> weights;
  double get listening => weights[0];
  double get attention => weights[1];
  double get thought => weights[2];
  double get writing => weights[3];
  double get talk => weights[4];
  double get error => weights[5];
  double get sleep => weights[6];
  double get success => weights[7];
  late final Color shade = Color.lerp(coat, const Color(0xff311628), .32)!;
  late final Color glint = Color.lerp(coat, Colors.white, .58)!;
  late final Color ink =
      (coat.computeLuminance() - detail.computeLuminance()).abs() < .17
      ? Color.lerp(
          detail,
          coat.computeLuminance() > .35 ? Colors.black : Colors.white,
          .68,
        )!
      : detail;
  late final Color lamp = ink.computeLuminance() > .36
      ? _black
      : const Color(0xfffff4dc);
  late final p = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  late Canvas c;
  _Bend? bend;
  Matrix4 local = Matrix4.identity(), inverse = Matrix4.identity();
  double sin(double n, [double shift = 0]) => m.sin(t * 2 * m.pi * n + shift);
  double bump(double center, double width) {
    if (gesture <= 0 || gesture >= 1) return 0;
    final d = (gesture - center) / width;
    return m.exp(-d * d);
  }

  double ramp(double start, double end) => Curves.easeInOut.transform(
    ((gesture - start) / (end - start)).clamp(0, 1),
  );
  late final flick = gesture == 0 ? 0.0 : ramp(0, .23) * (1 - ramp(.6, 1));
  late final attack = flick - .17 * bump(.075, .043) + .09 * bump(.31, .055);
  late final rhythm = .52 + .24 * sin(4) + .15 * sin(7, 1.1) + .09 * sin(11);
  late final energy =
      (listening * (.32 + .68 * rhythm) +
              talk * rhythm +
              .68 * attention +
              .4 * thought +
              .52 * writing +
              .8 * success +
              .23 * error +
              .12 * sleep * (1 + sin(1)))
          .clamp(0.0, 1.0);
  late final drive = (energy + attack).clamp(-.14, 1.15);
  late final look =
      thought * 5 * sin(1) + writing * 5 * sin(3) + listening * 3 * sin(1);
  late final pulse = attention * (1 - attention) * 4;
  late final shut =
      (1 - sleep) * (1 - .95 * bump(.108, .032)) * (1 - .82 * pulse * pulse);
  void anchor(
    double x,
    double y,
    double angle,
    void Function() body, {
    double sx = 1,
    double sy = 1,
  }) {
    c.save();
    final old = local, undo = inverse;
    if (bend != null) {
      local = local.clone()
        ..translateByDouble(x, y, 0, 1)
        ..rotateZ(angle)
        ..scaleByDouble(sx, sy, 1, 1);
      inverse = Matrix4.inverted(local);
    }
    c.translate(x, y);
    c.rotate(angle);
    c.scale(sx, sy);
    body();
    local = old;
    inverse = undo;
    c.restore();
  }

  Paint fill(Color color) => p
    ..style = PaintingStyle.fill
    ..color = color;
  Paint pen(Color color, double w) => fill(color)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w;
  void path(_Contour v, Color color) => trace(v, fill(color));
  void oval(double x, double y, double w, double h, Color color) {
    if (lit || bend != null)
      return rounded(Offset(x, y), w, h, w / 2, h / 2, color);
    c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: w, height: h),
      fill(color),
    );
  }

  void dot(double x, double y, double r, Color color) =>
      oval(x, y, 2 * r, 2 * r, color);
  void box(double x, double y, double w, double h, double r, Color color) {
    if (lit || bend != null) {
      final radius = m.min(r, m.min(w, h) / 2);
      return rounded(Offset(x, y), w, h, radius, radius, color);
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        Radius.circular(r),
      ),
      fill(color),
    );
  }

  void line(double x, double y, double u, double v, double w, Color col) =>
      c.drawLine(project(x, y), project(u, v), pen(col, w));
  void arc(
    Offset center,
    double r,
    double start,
    double length,
    double w,
    Color col,
  ) {
    if (bend == null) {
      c.drawArc(
        Rect.fromCircle(center: center, radius: r),
        start,
        length,
        false,
        pen(col, w),
      );
      return;
    }
    final x = center.dx, y = center.dy;
    final p = contour()..moveTo(x + r * m.cos(start), y + r * m.sin(start));
    for (int i = 1; i <= 32; i++) {
      final a = start + length * i / 32;
      p.lineTo(x + r * m.cos(a), y + r * m.sin(a));
    }
    trace(p, pen(col, w));
  }

  void star(double x, double y, double r, Color col) {
    path(
      contour()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x + .12 * r, y - .1 * r, x + r, y)
        ..quadraticBezierTo(x + .12 * r, y + .1 * r, x, y + r)
        ..quadraticBezierTo(x - .12 * r, y + .1 * r, x - r, y)
        ..quadraticBezierTo(x - .12 * r, y - .1 * r, x, y - r),
      col,
    );
  }

  void eyes(
    double span,
    double y, {
    double h = 18,
    double w = 10,
    bool squared = false,
    bool stars = false,
  }) {
    for (final side in _sides) {
      final x = side * span + look + (lit ? yaw * 7 : 0);
      final Y = y - 3 * thought + 3 * writing - 2 * attention;
      final height = (h + 5 * attention + 2 * drive) * shut;
      final width = compact ? m.max(12.0, w) : w;
      anchor(x, Y, side * (.32 * error - .17 * success), () {
        if (success > .65 || sleep > .65) {
          final sign = success > .65 ? -1.0 : 1.0;
          trace(
            contour()
              ..moveTo(-7, 0)
              ..quadraticBezierTo(0, 9 * sign, 7, 0),
            pen(lamp, compact ? 6 : 4),
          );
        } else if (stars && height > 9) {
          star(0, 0, height * .69, lamp);
        } else {
          box(
            0,
            0,
            width,
            m.max(compact ? 6 : 3.0, height),
            squared ? 1.6 : 9,
            lamp,
          );
        }
      });
    }
  }

  void mouth(double y, {double width = 9}) {
    if (compact) return;
    if (talk > .02) {
      box(0, y, width + 3, 3 + 10 * talk * rhythm, 5, lamp);
    } else if (error > .02) {
      line(-4, y, 4, y, 2.6, lamp);
    } else {
      trace(
        contour()
          ..moveTo(-4, y)
          ..quadraticBezierTo(0, y + 4 + success * 4, 4, y),
        pen(lamp, 2.2),
      );
    }
  }

  void cheek(double x, double y) {
    if (compact) return;
    for (final s in _sides) {
      box(x * s, y, 9, 3, 2, coat.withValues(alpha: .68));
    }
  }

  void paint(Canvas canvas, Size size) {
    c = canvas;
    final k = m.min(
      size.width /
          (compact ? (id == 1 || id == 5 || id == 7 ? 200 : 174) : 242),
      size.height / (compact ? 174 : 202),
    );
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate(size.width / 2, size.height / 2);
    c.scale(k);
    if (!compact) {
      final room = 1 - .105 * flick;
      c.scale(room);
    }
    bend = null;
    if (!compact) {
      final area = Rect.fromCenter(
        center: const Offset(0, 7),
        width: 230,
        height: 185,
      );
      c.drawOval(
        area,
        Paint()
          ..shader = RadialGradient(
            colors: [
              coat.withValues(alpha: .105 + .065 * energy),
              coat.withValues(alpha: 0),
            ],
          ).createShader(area),
      );
    }
    final recoil = error * m.sin(error * m.pi * 4) * (1 - error) * 10;
    c.translate(recoil, 3 * sleep - 4 * success);
    if (lit) {
      atmosphere();
      trails(false);
    }
    c.save();
    if (!compact && id == 2) shatter();
    moveBody();
    if (lit) {
      illustrated(drawBody);
    } else {
      drawBody();
    }
    c.restore();
    bend = null;
    if (lit) {
      trails(true);
    }
    c.restore();
  }

  void drawBody() {
    switch (id) {
      case 0:
        calliope();
      case 1:
        echo();
      case 2:
        pixel();
      case 3:
        iris();
      case 4:
        sprout();
      case 5:
        orion();
      case 6:
        crown();
      case 7:
        bolt();
      case 8:
        moon();
      case 9:
        flora();
      case 10:
        astra();
      case 11:
        radar();
      case 12:
        bulldog();
    }
  }
}

const _sides = [-1.0, 1.0];
const _black = Color(0xff19151e), _ivory = Color(0xfffff2db);

extension _Faces on _Drawing {
  void calliope() {
    if (!compact) {
      orbit(false);
    }
    anchor(
      0,
      9 - 29 * unfold,
      -.09 * thought + .08 * look / 5,
      () {
        for (final s in _sides) {
          anchor(
            36 * s,
            -22,
            s *
                (.51 -
                    .25 * drive +
                    .24 * sleep +
                    .16 * listening * sin(2, s) +
                    .22 * flick * sin(1, s)),
            () {
              path(
                contour()
                  ..moveTo(-22, 7)
                  ..quadraticBezierTo(-24, -25, 7, -56)
                  ..quadraticBezierTo(14, -64, 18, -51)
                  ..quadraticBezierTo(26, -18, 12, 9),
                coat,
              );
              path(
                contour()
                  ..moveTo(-10, -7)
                  ..quadraticBezierTo(-6, -27, 11, -43)
                  ..lineTo(10, -8),
                shade,
              );
              if (!compact)
                for (int i = 0; i < 3; i++) {
                  line(-5.0 + i * 3, -13.0 - 6 * i, 6, -14.0 - 6 * i, 2, glint);
                }
            },
            sx: s,
          );
        }
        path(
          contour()
            ..moveTo(-64, 1)
            ..cubicTo(-63, -56, 61, -57, 64, 1)
            ..cubicTo(65, 31, 27, 33, 7, 43)
            ..quadraticBezierTo(0, 46, -7, 43)
            ..cubicTo(-27, 33, -65, 31, -64, 1),
          coat,
        );
        path(
          contour()
            ..moveTo(-53, -1)
            ..cubicTo(-52, -31, -20, -33, 0, -24)
            ..cubicTo(20, -33, 52, -31, 53, -1)
            ..cubicTo(53, 24, 21, 18, 0, 32)
            ..cubicTo(-21, 18, -53, 24, -53, -1),
          ink,
        );
        eyes(21, -3, h: 14);
        cheek(35, 9);
        if (!compact) {
          path(
            contour()
              ..moveTo(-5, 10)
              ..lineTo(5, 10)
              ..quadraticBezierTo(0, 19, -5, 10),
            coat,
          );
          if (talk > 0) mouth(19);
        }
      },
      sx: 1 - .12 * unfold,
      sy: 1 - .12 * unfold,
    );
    if (!compact) {
      orbit(true);
    }
  }

  void echoEar(double s) {
    final lag = s < 0 ? 0 : .16;
    final beat =
        (bump(.28 + lag, .12) + .6 * bump(.57 + lag, .1)) +
        .6 * energy * (.5 + .5 * sin(4, s));
    if (!compact && beat > .08 && flick == 0)
      for (int i = 0; i < 2; i++) {
        arc(
          Offset(s * 51, 0),
          41 + 8 * i + beat * 9,
          (s < 0 ? m.pi : 0) - .48,
          .96,
          2,
          coat.withValues(alpha: (beat * .65 / (1 + i)).clamp(0, 1)),
        );
      }
    anchor(52 * s, 0, s * (.18 * beat), () {
      for (int j = 0; j < 3; j++) {
        oval(
          s * (17 - j * 9 + beat * (13 - 5 * j)),
          0,
          25,
          38 + j * 11 + 5 * beat,
          j == 1 ? ink : coat,
        );
      }
      line(17 * s, -7, 17 * s, 7, 4, glint);
    });
  }

  void echo() {
    final bounce =
        3 * energy * sin(4) + 8 * bump(.22, .09) - 5 * bump(.36, .08);
    anchor(0, -bounce, 0, () {
      for (final s in _sides) {
        echoEar(s);
      }
      arc(Offset.zero, 53, m.pi + .05, m.pi - .1, 8, coat);
      box(0, 0, 103, 92, 45, coat);
      box(0, 2, 86, 73, 36, ink);
      for (int j = -3; j <= 3; j++) {
        final v = .5 + .5 * sin(5, j * 1.26);
        final h =
            6 +
            (1 - j.abs() / 4) *
                (shut *
                    (12 +
                        24 * v * energy +
                        22 * flick * m.pow(m.cos(gesture * 12 + j * .6), 2)));
        box(j * 9.0, 1, compact ? 6 : 5, h, 4, j.abs() == 3 ? coat : lamp);
      }
      if (!compact) mouth(21);
    });
  }

  void pixelBlock(int row, int j, int q) {
    final lag = ((row * 13 + j * 17) % 9) * .011;
    final dis = compact
        ? 0.0
        : ramp(.13 + lag, .4 + lag) * (1 - ramp(.53 + lag, .82 + lag));
    final x = (j - 4.5) * 12, y = (row - 4) * 12.0;
    final sc = 1 - .42 * dis;
    final a = m.atan2(y, x) + 1.3 * dis;
    final radius = 75 + ((row * 17 + j * 73) % 57);
    box(
      x * (1 - dis) + dis * radius * m.cos(a),
      y * (1 - dis) +
          dis * radius * .72 * m.sin(a) -
          ((j + q) % 5 == 0 && row < 2 ? 12 * energy : 0),
      12.2 * sc,
      12.2 * sc,
      .45,
      (q + j + row) % 7 == 0 && energy > .2 ? glint : coat,
    );
  }

  void pixelGrid(int q) {
    const columns = [
      '..X....X..',
      '.XXX..XXX.',
      'XXXXXXXXXX',
      'X........X',
      'X........X',
      'X........X',
      'XX......XX',
      '.XXXXXXXX.',
      '..XX..XX..',
    ];
    for (int row = 0; row < 9; row++) {
      for (int j = 0; j < 10; j++) {
        if (columns[row][j] != 'X') continue;
        pixelBlock(row, j, q);
      }
    }
  }

  void pixel() {
    double step(double x) => (x * 6).round() / 6;
    final kick = step(flick);
    final q = (t * 8).floor();

    anchor(0, 4 - step(bump(.28, .1)) * 12, 0, () {
      final burst = compact ? 0.0 : ramp(.15, .4) * (1 - ramp(.57, .9));
      box(0, 4, 99 - 26 * burst, 67 - 12 * burst, 1 + 23 * burst, ink);
      pixelGrid(q);
      for (final s in _sides) {
        final x = s * 21 + step(look / 6) * 6;
        if (kick > .5 || success > .5) {
          for (int j = -1; j <= 1; j++) {
            box(x + 8 * j, 3, 7, 7, 0, lamp);
            box(x, 3.0 + 8 * j, 7, 7, 0, lamp);
          }
        } else {
          box(x, 4, 13, 5 + step(shut) * 12, 0, lamp);
          if (!compact && shut > .4) box(x - 3, 0, 5, 5, 0, coat);
        }
      }
      box(0, 19, 12 + step(voice) * 8, 4 + step(voice) * 7, 0, coat);
    });
  }

  double get voice => talk * rhythm;
  void iris() {
    final aperture =
        (.28 +
                .38 * drive +
                .2 * thought * sin(2) -
                .5 * bump(.15, .06) +
                .32 * bump(.32, .08))
            .clamp(.02, 1.0);
    for (final s in _sides) {
      anchor(35 * s, -30, s * (.36 + .5 * drive), () {
        box(0, -13, 25, 49, 13, coat);
        box(0, -18, 10, 22, 5, shade);
      });
    }
    dot(0, 3, 59, shade);
    dot(0, 0, 59, coat);
    dot(0, 0, 51, ink);
    for (int i = 0; i < 9; i++) {
      anchor(0, 0, 2 * m.pi * i / 9 + aperture * .94, () {
        final r = 16 + 17 * aperture;
        path(
          contour()
            ..moveTo(-6, -49)
            ..quadraticBezierTo(13, -50, 25, -40)
            ..lineTo(-2, -r)
            ..lineTo(-17, -r + 3)
            ..close(),
          i % 3 == 0 ? glint : coat.withValues(alpha: .68),
        );
      });
    }
    final x = look + 8 * flick * m.sin(gesture * 9),
        y = -4 * attention - 6 * thought + 4 * writing;
    oval(x, y, 28 + 13 * aperture, 4 + shut * (25 + 13 * aperture), lamp);
    if (shut > .4) {
      dot(x + 2, y, 8 + 4 * aperture, ink);
      dot(x - 3, y - 4, 3.4, lamp);
    }
    if (!compact) arc(Offset.zero, 55, -2.8, .8, 2, glint);
  }

  void sprout() {
    final sway = 10 * energy * sin(1) + 14 * flick * m.sin(gesture * 8);
    final y = -34 - 22 * drive + 12 * sleep;
    trace(
      contour()
        ..moveTo(0, -9)
        ..quadraticBezierTo(-sway, -36, sway, y),
      pen(coat, 7),
    );
    for (final s in _sides) {
      final grow = .82 + .22 * drive + .14 * bump(s > 0 ? .25 : .4, .08);
      anchor(
        sway,
        y + .5,
        s * (.99 + .37 * sleep - .2 * drive + .14 * sin(2, s) * energy),
        () {
          path(
            contour()
              ..moveTo(0, 4)
              ..cubicTo(-24, -7, -19, -31, 0, -46)
              ..cubicTo(18, -28, 23, -9, 0, 4),
            s < 0 ? coat : glint,
          );
          if (!compact) line(0, 1, 0, -31, 2.5, shade);
        },
        sx: grow,
        sy: grow,
      );
    }
    anchor(0, 22, .05 * sway / 10, () {
      path(
        contour()
          ..moveTo(-52, 3)
          ..cubicTo(-54, -29, -17, -51, 0, -49)
          ..cubicTo(19, -50, 57, -22, 52, 6)
          ..cubicTo(49, 56, -51, 55, -52, 3),
        coat,
      );
      oval(0, 4, 81, 57, ink);
      eyes(16, 1, w: 9, h: 15);
      mouth(13);
      cheek(28, 11);
    });
    if (flick > .05 && !compact) {
      for (final s in _sides)
        star(s * (44 + 20 * gesture), -30 - 23 * gesture, 7 * flick, glint);
    }
  }

  void constellationEdge(Offset last, Offset pos, int j, double unfold) {
    line(last.dx, last.dy, pos.dx, pos.dy, compact ? 4 : 1.6, coat);
    if (!compact && unfold > 0) {
      final v = ramp(.09 + .125 * j, .22 + .125 * j);
      final head = Offset.lerp(last, pos, v)!;
      line(
        last.dx,
        last.dy,
        head.dx,
        head.dy,
        3.3,
        glint.withValues(alpha: unfold),
      );
      if (v > 0 && v < 1) star(head.dx, head.dy, 7 * unfold, glint);
    }
  }

  void constellation(double s, double spread, double unfold) {
    Offset? last;
    for (int j = 0; j < 4; j++) {
      final u = j / 3;
      final offset =
          sin(1, j * .9 + s) * energy * 6 + flick * 10 * m.sin(gesture * 9 - j);
      final pos = Offset(
        s * (53 + spread + 17 * m.sin(m.pi * u) + offset),
        -40 + u * 90 + offset,
      );
      if (last != null) {
        constellationEdge(last, pos, j, unfold);
      }
      if (j == 0 && !compact && unfold > 0) {
        final v = Offset.lerp(pos, const Offset(0, -75), ramp(.17, .40))!;
        line(pos.dx, pos.dy, v.dx, v.dy, 2, coat.withValues(alpha: unfold));
        if (s > 0) star(v.dx, v.dy, 11 * unfold, glint);
      }
      final flash =
          bump(.16 + .15 * j, .09) + energy * (.5 + .5 * sin(2, -j * 1.45 + s));
      star(pos.dx, pos.dy, 6 + 5 * flash, glint);
      last = pos;
    }
  }

  void orion() {
    final spread = drive * 11;
    final unfold = ramp(.09, .36) * (1 - ramp(.68, .94));
    // Turn the cat's two arcs into a constellation, one vertex at a time.
    for (final s in _sides) {
      anchor(
        s * 28,
        -23,
        s * (.23 + .15 * energy + .22 * sleep + .26 * unfold),
        () {
          path(
            contour()
              ..moveTo(-12, 0)
              ..lineTo(0, -50)
              ..lineTo(22, 9)
              ..close(),
            coat,
          );
        },
        sx: s,
      );
    }
    path(
      contour()
        ..moveTo(-46, -11)
        ..lineTo(0, -36)
        ..lineTo(46, -11)
        ..lineTo(33, 28)
        ..lineTo(0, 55)
        ..lineTo(-33, 28)
        ..close(),
      coat,
    );
    path(
      contour()
        ..moveTo(-36, -8)
        ..lineTo(0, -23)
        ..lineTo(36, -8)
        ..lineTo(24, 21)
        ..lineTo(0, 38)
        ..lineTo(-24, 21)
        ..close(),
      ink,
    );
    eyes(15, 3, stars: true, h: 14);
    mouth(19);
    for (final s in _sides) {
      constellation(s, spread, unfold);
    }
  }

  void crown() {
    final bow = bump(.36, .13);
    anchor(
      0,
      7 + 13 * bow + 4 * sleep,
      .16 * thought + .12 * error - .07 * flick,
      () {
        final lift = 13 * bump(.56, .12) + 7 * drive;
        for (final s in _sides) {
          anchor(s * 43, -10, s * (.12 + .26 * energy), () {
            path(
              contour()
                ..moveTo(-20, 1)
                ..lineTo(13, -47)
                ..quadraticBezierTo(21, -57, 21, -43)
                ..lineTo(13, 9)
                ..close(),
              coat,
            );
            dot(18, -46, 6, glint);
          }, sx: s);
        }
        final peak = -54 - lift;
        path(
          contour()
            ..moveTo(-57, 2)
            ..lineTo(-31, -41)
            ..lineTo(-18, -29)
            ..lineTo(0, peak)
            ..lineTo(18, -29)
            ..lineTo(31, -41)
            ..lineTo(57, 2)
            ..quadraticBezierTo(60, 44, 0, 56)
            ..quadraticBezierTo(-60, 44, -57, 2),
          coat,
        );
        path(
          contour()
            ..moveTo(-45, 0)
            ..quadraticBezierTo(0, -19, 45, 0)
            ..quadraticBezierTo(42, 34, 0, 43)
            ..quadraticBezierTo(-42, 34, -45, 0),
          ink,
        );
        star(0, peak + 21, 11 + 3 * drive, ink);
        anchor(0, 10 * bow, 0, () {
          eyes(19, 12, h: 12);
          mouth(26);
        });
        if (!compact) {
          for (final s in _sides) dot(52 * s, 28, 4 + 2 * energy, glint);
        }
      },
    );
  }

  void bolt() {
    final dash =
        23 * bump(.32, .062) -
        7 * bump(.17, .08) -
        9 * bump(.6, .09) +
        energy * 5 * sin(4);
    final surge = bump(.32, .085) + .76 * bump(.68, .068);
    if (!compact && surge > .02) {
      for (final side in _sides) {
        final x = side * 82;
        final z = 19 * surge;
        final arc = contour()
          ..moveTo(x, -38)
          ..lineTo(x + z * side, -10)
          ..lineTo(x - 1 * side, -16)
          ..lineTo(x + z * side, 13)
          ..lineTo(x - 3 * side, 7)
          ..lineTo(x + side * z * .6, 34);
        trace(arc, pen(coat.withValues(alpha: surge * .22), 9));
        trace(arc, pen(glint.withValues(alpha: surge), 3));
        star(x + side * z * .6, 34, 8 * surge, glint);
      }
    }
    anchor(dash, -10 * surge, -.14 + .06 * drive - .11 * surge, () {
      for (final s in _sides) {
        anchor(37 * s, 0, .18 * s * drive, () {
          final tip = 68 + 10 * drive + 6 * sin(4, s) * energy;
          path(
            contour()
              ..moveTo(-19, -12)
              ..lineTo(28, -tip)
              ..lineTo(22, -34)
              ..lineTo(45, -39)
              ..lineTo(9, 11)
              ..lineTo(-5, 0)
              ..close(),
            coat,
          );
          if (!compact) line(18, -35, 5, -17, 3, glint);
        }, sx: s);
      }
      box(0, 7, 100, 76, 27, coat);
      path(
        contour()
          ..moveTo(-44, -14)
          ..lineTo(44, -14)
          ..lineTo(31, 23)
          ..lineTo(-23, 32)
          ..close(),
        ink,
      );
      for (final s in _sides) {
        anchor(s * 18 + look, 5, .36 * s, () {
          box(0, 0, 17 + 4 * surge, 4 + 8 * shut, 3, lamp);
        });
      }
      path(
        contour()
          ..moveTo(-7, 34)
          ..lineTo(25, 32)
          ..lineTo(1, 54)
          ..lineTo(11, 53)
          ..lineTo(-24, 77)
          ..lineTo(-8, 52)
          ..lineTo(-26, 53)
          ..close(),
        shade,
      );
      if (!compact) mouth(18);
      if (flick > .1 || energy > .1)
        for (int j = 0; j < 3; j++) {
          final x = -54.0 - j * 7;
          line(x, 9.0 + 10 * j, x - 18 * drive, 9.0 + 10 * j, 3, glint);
        }
    });
  }

  void moon() {
    final drift = energy * sin(1) + flick * m.sin(gesture * 7);
    anchor(-7, 7 * drift, .18 * drift - .12 * sleep, () {
      final x = 17 + 14 * drive;
      path(
        contour()
          ..moveTo(x, -63)
          ..cubicTo(-77, -80, -88, 62, -5, 66)
          ..quadraticBezierTo(39, 71, 63, 27)
          ..cubicTo(7, 53, -23, -40, x, -63),
        coat,
      );
      path(
        contour()
          ..moveTo(-50, 11)
          ..quadraticBezierTo(-41, 55, 6, 52)
          ..quadraticBezierTo(-43, 66, -50, 11),
        shade,
      );
      anchor(10, 0, -.2 * drift, () {
        for (final s in _sides)
          path(
            contour()
              ..moveTo(s * 12, -20)
              ..lineTo(s * 32, -42)
              ..lineTo(s * 32, -8)
              ..close(),
            glint,
          );
        oval(0, 0, 80, 66, glint);
        oval(0, 0, 66, 52, ink);
        eyes(14, -2, h: 11, w: 8);
        mouth(11);
      });
      final angle = -1.04 + drift * .5 + gesture * 2 * m.pi;
      star(
        10 + 63 * m.cos(angle),
        60 * m.sin(angle),
        10 + 3 * drive,
        lamp == _black ? coat : _ivory,
      );
    });
  }

  void flora() {
    final open = drive * .4 + .32 - .28 * sleep;
    for (int i = 0; i < 9; i++) {
      final z = 2 * m.pi * i / 9;
      final delay = bump(.19 + i * .061, .09);
      anchor(0, 0, z + .12 * energy * sin(1) + .25 * flick, () {
        final len = 38 + open * 18 + delay * 16 + 4 * energy * sin(2, z * 2);
        oval(0, -len, 34 + 6 * delay, 47, i % 3 == 0 ? glint : coat);
        if (!compact) oval(0, -len + 7, 9, 22, shade.withValues(alpha: .46));
      });
    }
    dot(0, 0, 45, shade);
    dot(0, 0, 40, ink);
    eyes(16, -3, h: 16);
    cheek(26, 10);
    mouth(12);
  }

  void astra() {
    final spin = Curves.easeInOutCubic.transform(gesture) * 2 * m.pi;
    anchor(0, 0, spin + .1 * sin(1) * energy, () {
      for (int i = 0; i < 4; i++) {
        anchor(0, 0, i * m.pi / 2, () {
          final len = 70 + 11 * drive + 4 * energy * sin(3, i * m.pi);
          path(
            contour()
              ..moveTo(-32, -26)
              ..quadraticBezierTo(-14, -35, -6, -len + 8)
              ..quadraticBezierTo(0, -len - 7, 6, -len + 8)
              ..quadraticBezierTo(14, -35, 32, -26)
              ..close(),
            coat,
          );
          if (!compact) star(0, -len + 18, 5, glint);
        });
      }
      box(0, 0, 80, 80, 27, coat);
      box(0, 0, 66, 66, 23, ink);
    });
    eyes(15, -1, h: 15, stars: true);
    mouth(15);
    for (final s in _sides) {
      final theta = spin + .7 + (s > 0 ? m.pi : 0);
      star(70 * m.cos(theta), 70 * m.sin(theta), 6 + 5 * flick, glint);
    }
  }

  void radar() {
    final angle =
        .85 * energy * sin(1) +
        1.08 * flick * m.sin(gesture * m.pi * 2) -
        .4 * sleep;
    anchor(0, 4, angle, () {
      line(0, -19, 0, -71, 6, shade);
      dot(0, -70, 9, glint);
      path(
        contour()
          ..moveTo(-58, -53)
          ..quadraticBezierTo(0, -31, 58, -53)
          ..cubicTo(43, 11, -43, 11, -58, -53),
        coat,
      );
      trace(
        contour()
          ..moveTo(-56, -52)
          ..quadraticBezierTo(0, -31, 56, -52),
        pen(glint, 5),
      );
      if (!compact) {
        for (int i = 0; i < 3; i++) {
          final v = (i / 3 + t * 3) % 1;
          arc(
            const Offset(0, -68),
            12 + 18 * v,
            m.pi + .6,
            m.pi - 1.2,
            2,
            glint.withValues(alpha: energy * (1 - v)),
          );
        }
      }
    });
    box(0, 25, 90, 66, 20, coat);
    for (final s in _sides) {
      box(s * 48, 22, 14, 26, 6, glint);
      box(s * 23, 58, 14, 14, 5, shade);
    }
    box(0, 22, 75, 41, 18, ink);
    final scan = (angle * 22 + look).clamp(-22.0, 22.0);
    box(scan, 22, 12, 4 + 21 * shut, 6, lamp);
    if (!compact) {
      for (final s in _sides) dot(scan + 9 * s, 22, 1.6, lamp);
      for (int i = -1; i < 2; i++) dot(i * 7.0, 50, 1.9, ink);
    }
  }

  void bulldog() {
    final sniff =
        bump(.24, .052) +
        bump(.415, .062) +
        .46 * listening * (.5 + .5 * sin(4));
    final tilt =
        -.22 * bump(.69, .16) -
        .16 * thought +
        .09 * listening * sin(1) +
        .08 * attention;
    anchor(0, 10 - 4 * sniff + 4 * sleep, tilt, () {
      for (final s in _sides) {
        anchor(
          40 * s,
          -25,
          s *
              (.29 -
                  .12 * s +
                  .33 * sleep -
                  .16 * attention +
                  .13 * listening * sin(2, s) -
                  .22 * bump(s < 0 ? .52 : .72, .085)),
          () {
            box(0, -20, 40, 77, 20, coat);
            box(0, -20, 34, 71, 17, ink);
            if (!compact) box(0, -25, 17, 45, 9, Color.lerp(ink, coat, .24)!);
          },
        );
      }
      box(0, 6, 130, 105, 43, coat);
      for (final s in _sides) {
        anchor(0, 0, 0, () {
          path(
            contour()
              ..moveTo(19, -43)
              ..cubicTo(43, -50, 62, -30, 61, 4)
              ..quadraticBezierTo(64, 42, 38, 45)
              ..quadraticBezierTo(36, 13, 13, 10)
              ..quadraticBezierTo(5, 0, 14, -19)
              ..close(),
            ink,
          );
        }, sx: s);
      }
      dot(-17, -34, 5, ink);
      eyes(34, -5, w: 12, h: 19);
      final puff = sniff * 4 + voice * 3;
      box(0, 32 + voice * 3, 36, 11 + voice * 9, 7, ink);
      if (voice > .05) box(0, 37, 14, 9 * voice, 5, const Color(0xffff8e86));
      for (final s in _sides) {
        oval(
          s * (15 + puff * .35),
          24 + voice,
          45 + puff,
          32 + sniff * 3,
          Color.lerp(coat, ink, .1)!,
        );
        if (!compact) {
          dot(22 * s, 23, 1.9, ink);
          dot(27 * s, 28, 1.6, ink);
        }
      }
      box(0, 24, 6, 18, 3, ink);
      trace(
        contour()
          ..moveTo(-16, 34)
          ..quadraticBezierTo(-8, 39, 0, 31)
          ..quadraticBezierTo(8, 39, 16, 34),
        pen(ink, compact ? 5 : 3),
      );
      box(0, 14 - sniff * 3, 27 + sniff * 3, 16, 8, ink);
      if (!compact)
        line(
          -5,
          11 - sniff * 3,
          0,
          11 - sniff * 3,
          2,
          Color.lerp(coat, ink, .4)!,
        );
    });
  }
}
