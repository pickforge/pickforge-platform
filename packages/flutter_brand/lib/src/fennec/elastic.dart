part of '../fennec.dart';

// Deform the actual contours in head space, including nested ear and eye pivots.
// The Jacobian varies with height so the crown can lag behind the chin.
class _Bend {
  const _Bend(this.bow, this.taper, this.curl);
  final double bow, taper, curl;
  Offset at(Offset p) {
    final u = p.dx / 75, v = p.dy / 75;
    return Offset(
      p.dx + bow * (v * v - .23) + taper * u * v,
      p.dy + curl * (u * u - .25) - taper * .36 * v * v,
    );
  }
}

class _Contour {
  _Contour(this.map);
  final Offset Function(double, double) map;
  final data = Path();
  double x = 0, y = 0;
  void moveTo(double a, double b) {
    final p = map(a, b);
    data.moveTo(p.dx, p.dy);
    x = a;
    y = b;
  }

  void lineTo(double a, double b) {
    final mid = map((x + a) / 2, (y + b) / 2);
    final start = map(x, y), end = map(a, b);
    final control = mid * 2 - (start + end) * .5;
    data.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    x = a;
    y = b;
  }

  void quadraticBezierTo(double a, double b, double u, double v) {
    final q = map(a, b), p = map(u, v);
    data.quadraticBezierTo(q.dx, q.dy, p.dx, p.dy);
    x = u;
    y = v;
  }

  void cubicTo(double a, double b, double e, double f, double u, double v) {
    final q = map(a, b), r = map(e, f), p = map(u, v);
    data.cubicTo(q.dx, q.dy, r.dx, r.dy, p.dx, p.dy);
    x = u;
    y = v;
  }

  void close() => data.close();
}

extension _Elastic on _Drawing {
  Offset project(double x, double y) {
    final point = Offset(x, y);
    if (bend == null) return point;
    final world = MatrixUtils.transformPoint(local, point);
    return MatrixUtils.transformPoint(inverse, bend!.at(world));
  }

  _Contour contour() => _Contour(project);
  void trace(_Contour shape, Paint brush) {
    if (lit && brush.style == PaintingStyle.fill && brush.color.a > .98) {
      pigment(shape.data, brush.color);
    } else {
      c.drawPath(shape.data, brush);
    }
  }

  void rounded(
    Offset center,
    double w,
    double h,
    double rx,
    double ry,
    Color color,
  ) {
    final x = center.dx, y = center.dy;
    final a = x - w / 2, b = x + w / 2, l = y - h / 2, d = y + h / 2;
    final u = rx * .447715, v = ry * .447715;
    final p = contour()
      ..moveTo(a + rx, l)
      ..lineTo(b - rx, l)
      ..cubicTo(b - u, l, b, l + v, b, l + ry)
      ..lineTo(b, d - ry)
      ..cubicTo(b, d - v, b - u, d, b - rx, d)
      ..lineTo(a + rx, d)
      ..cubicTo(a + u, d, a, d - v, a, d - ry)
      ..lineTo(a, l + ry)
      ..cubicTo(a, l + v, a + u, l, a + rx, l)
      ..close();
    trace(p, fill(color));
  }

  // One squash, a free flight, a landing and a smaller, delayed return.
  // The three times and the travel axis belong to each character.
  void moveBody() {
    bend = null;
    if (compact) return;
    final g = gesture;
    final active = g > 0 && g < 1;
    final breathe =
        (.034 * listening + .062 * talk) * m.sin(8 * m.pi * t) +
        .022 * sleep * sin(1);
    if (!active) {
      if (breathe != 0) c.scale(1 - breathe * .62, 1 + breathe);
      return;
    }
    final (launch, land, height, travel, turn, soft) = const [
      (.16, .76, 14.0, 13.0, .25, 1.1),
      (.13, .46, 12.0, 18.0, .18, .7),
      (.18, .72, 11.0, 0.0, .0, .0),
      (.18, .68, 21.0, 23.0, 1.0, .55),
      (.15, .64, 15.0, 10.0, .18, 1.15),
      (.17, .68, 18.0, 14.0, .34, .92),
      (.34, .72, 18.0, 0.0, .12, .9),
      (.16, .55, 14.0, 16.0, .2, .66),
      (.16, .76, 21.0, 19.0, -.6, .85),
      (.16, .69, 13.0, 7.0, .17, .7),
      (.12, .69, 13.0, 13.0, .1, .5),
      (.16, .68, 15.0, 14.0, .16, .75),
      (.17, .58, 23.0, 16.0, .17, 1.15),
    ][id];
    final u = ((g - launch) / (land - launch)).clamp(0.0, 1.0);
    final lift = 4 * u * (1 - u);
    final gather = bump(launch - .05, .064), push = bump(launch + .038, .052);
    final impact = bump(land + .026, .046), rebound = bump(land + .102, .051);
    final wobble = bump(land + .176, .043);
    final side = m.sin(2 * m.pi * u) * lift;
    final hop = id == 12 ? bump(.77, .058) : 0.0;
    final beat = id == 1
        ? bump(.56, .062) - bump(.67, .05) + .65 * bump(.80, .06)
        : 0.0;
    final squash =
        (.245 * gather -
            .17 * push +
            .26 * impact -
            .116 * rebound +
            .05 * wobble +
            .105 * beat) *
        soft;
    final zoom =
        1 -
        flick *
            switch (id) {
              0 => .23,
              7 => .21,
              4 => .17,
              2 => .10,
              _ => .115,
            };
    final yaw = id == 3
        ? 2 * m.pi * Curves.easeInOutCubic.transform(u)
        : turn * side;
    final y =
        44 * squash -
        height * lift +
        6 * impact -
        9 * hop +
        6 * gather -
        6 * rebound;
    final x = travel * side + beat * 12 + (id == 7 ? 13 * lift : 0);
    c.translate(x, y);
    c.rotate(yaw);
    c.scale(
      zoom * (1 + .76 * squash - .62 * breathe),
      zoom * (1 - squash + breathe),
    );
    if (soft > 0) {
      bend = _Bend(
        soft *
            (21 * side - 11 * gather + 12 * impact - 7 * rebound + 12 * beat),
        soft * (13 * push - 8 * gather + 8 * lift - 10 * impact),
        soft * (12 * lift - 13 * gather - 11 * impact + 8 * rebound),
      );
    }
  }
}

extension _Signature on _Drawing {
  // The front and back halves exchange depth as the orbit folds over itself.
  double get unfold => ramp(.40, .545) * (1 - ramp(.666, .80));
  void orbitLight(bool front, double fold, Offset Function(double) point) {
    final a =
        .29 +
        1.28 * attention +
        1.25 * sleep +
        thought * (1.21 + 1.26 * sin(1)) +
        .16 * listening * sin(1) +
        gesture * m.pi * 4;
    if (lit && flick > .01) {
      for (int j = 1; j <= 32; j++) {
        final v = a - j * .025, tail = 1 - j / 33;
        if ((m.sin(v) >= 0) == front)
          c.drawCircle(
            point(v),
            tail * 3.7,
            fill(glint.withValues(alpha: tail * .8 * flick)),
          );
      }
    }
    if ((m.sin(a) >= 0) == front) {
      if (lit) halo(point(a), 18, flare, .66);
      final p = point(a);
      c.drawCircle(p, 6, fill(ink));
      c.drawCircle(p, 4, fill(glint));
      if (fold > .03) star(p.dx, p.dy, 10 * fold, _ivory);
    }
  }

  void strokeWire(Path wire, bool front, int i, double fold) {
    final brush = pen(
      (i == 0 ? glint : coat).withValues(
        alpha: (front ? .92 : .64) - i.abs() * .19,
      ),
      i == 0 ? 1.6 : .88,
    );
    if (front && fold > 0) {
      brush.shader = LinearGradient(
        colors: [
          coat,
          coat.withValues(alpha: .8),
          coat.withValues(alpha: .05 + .92 * unfold),
          coat.withValues(alpha: .05 + .92 * unfold),
          coat.withValues(alpha: .8),
          coat,
        ],
        stops: const [0, .19, .35, .65, .81, 1],
      ).createShader(const Rect.fromLTRB(-114, -90, 114, 90));
    }
    c.drawPath(wire, brush);
    brush.shader = null;
  }

  void orbitWire(
    bool front,
    int i,
    double fold,
    Offset Function(double) point,
  ) {
    final wire = Path();
    final start = front ? 0.0 : m.pi;
    const segments = 64;
    for (int j = 0; j <= segments; j++) {
      final p = point(start + j * m.pi / segments);
      if (j == 0) {
        wire.moveTo(p.dx, p.dy);
      } else {
        wire.lineTo(p.dx, p.dy);
      }
    }
    strokeWire(wire, front, i, fold);
  }

  void orbit(bool front) {
    final fold = ramp(.13, .38) * (1 - ramp(.68, .91));
    final roll = ramp(.1, .56) * 2 * m.pi;
    final phase = 2 * m.pi * (t + gesture);
    final voiceLevel = m.max(listening, m.max(talk, flick));
    for (int i = -2; i <= 2; i++) {
      final angle = -.19 + .048 * i + .09 * attention + roll;
      final cosAngle = m.cos(angle), sinAngle = m.sin(angle);
      Offset point(double theta) {
        final x = m.cos(theta), y = m.sin(theta);
        final swell =
            voiceLevel *
                (m.sin(phase * 4 + x * 10 + i * .51) * 5 +
                    2 * m.sin(phase * 7 + x * 12)) +
            writing * 2 * m.sin(phase * 5 + x * 10) +
            sleep * 1.5 * sin(1);
        final dx = (96 - i.abs() * 2 + 5 * attention + 30 * fold) * x;
        final dy =
            (42 + 2.1 * i + 7 * attention) * y * (1 - fold) +
            fold * ((48 - 8 * unfold + 3 * i) * m.sin(2 * theta) + i * 3) +
            swell * y * y * y * y;
        return Offset(
          dx * cosAngle - dy * sinAngle,
          8 + 54 * unfold + dx * sinAngle + dy * cosAngle,
        );
      }

      orbitWire(front, i, fold, point);

      if (i == 0) {
        orbitLight(front, fold, point);
      }
    }
  }

  void shatter() {
    final f = ramp(.13, .40) * (1 - ramp(.58, .87));
    if (f == 0) return;
    for (int j = 0; j < 86; j++) {
      final a = j * 2.399963 + f * .5 + gesture * .9;
      final radius = .48 + .51 * ((j * 73) % 127) / 127;
      final x = (44 + 98 * f) * radius * m.cos(a);
      final y = (35 + 65 * f) * radius * m.sin(a);
      final w = (2 + (j % 5)) * f;
      box(x, y, w, w, .2, j % 3 == 0 ? glint : coat);
    }
  }
}
