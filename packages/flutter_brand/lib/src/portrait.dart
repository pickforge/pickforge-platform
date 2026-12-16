import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'theme.dart';
import 'tokens.g.dart';

enum ForgeBustState { idle, thinking, writing, needsYou, error, sleeping }

/// Supply one byte per pixel, row major, black transparent. Replace the bytes
/// when the pose changes. Without artwork, a procedural bust is used.
class ForgePortrait extends StatefulWidget {
  const ForgePortrait({
    super.key,
    this.state = ForgeBustState.idle,
    this.size = 90,
    this.bytes,
    this.width = 64,
    this.active = true,
    this.label,
  }) : assert(width > 0);
  final ForgeBustState state;
  final double size;
  final Uint8List? bytes;
  final int width;
  final bool active;
  final String? label;
  @override
  State<ForgePortrait> createState() => _PortraitState();
}

class ForgeLasca extends ForgePortrait {
  const ForgeLasca({
    super.key,
    super.size = 72,
    super.active,
    super.label,
    super.state,
    super.bytes,
    super.width,
  });
}

class _PortraitState extends State<ForgePortrait> {
  final key = UniqueKey();
  final frame = ValueNotifier(0);
  bool visible = false, reduced = false, enabled = false;
  Timer? timer;
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onStateChange: (_) => sync());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = forgeReducedMotion(context);
    enabled = TickerMode.valuesOf(context).enabled;
    sync();
  }

  @override
  void didUpdateWidget(ForgePortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != oldWidget.state) frame.value = 0;
    sync();
  }

  void sync() {
    final state = WidgetsBinding.instance.lifecycleState;
    final foreground = state == null || state == AppLifecycleState.resumed;
    final running = visible && enabled && widget.active && !reduced;
    final solid = widget is ForgeLasca && widget.size < 64;
    final finished = widget.state == ForgeBustState.error && frame.value >= 6;
    if (!foreground || !running || solid || finished) {
      timer?.cancel();
      timer = null;
      return;
    }
    timer ??= Timer.periodic(ForgeMotion.bustStep, (_) {
      frame.value++;
      if (widget.state == ForgeBustState.error) sync();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    lifecycle.dispose();
    frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lasca = widget is ForgeLasca;
    return VisibilityDetector(
      key: key,
      onVisibilityChanged: (info) {
        if (!mounted) return;
        visible = info.visibleFraction > 0;
        sync();
      },
      child: Semantics(
        label: widget.label ?? (lasca ? null : widget.state.name),
        image: true,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size(widget.size, lasca ? widget.size : widget.size * 1.2),
            painter: _Marble(
              widget,
              frame,
              reduced,
              ForgeTheme.of(context).accent,
            ),
          ),
        ),
      ),
    );
  }
}

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

class _Marble extends CustomPainter {
  _Marble(this.portrait, this.frame, this.reduced, this.accent)
    : super(repaint: frame);
  final ForgePortrait portrait;
  final ValueNotifier<int> frame;
  final bool reduced;
  final Color accent;
  bool get chip => portrait is ForgeLasca;
  ForgeBustState get state => portrait.state;
  double get seconds => reduced ? 0 : frame.value / ForgeMotion.bustFps;

  (double, double) light() {
    if (reduced) return (ForgeMotion.staticAzimuth, ForgeMotion.staticGlow);
    final pulse = sin(2 * seconds);
    if (chip) return (225 + 14 * pulse, .8 + .15 * pulse);
    return switch (state) {
      ForgeBustState.thinking => (225 + 55 * pulse, .42 + .1 * pulse),
      ForgeBustState.writing => (225 + 10 * pulse, .55),
      ForgeBustState.needsYou => (250.0, .82 + .18 * pulse),
      _ => (225 + 22 * sin(seconds), 0.0),
    };
  }

  void pose(Canvas canvas) {
    if (chip) return;
    final t = seconds;
    final breath = sin(t * 2);
    final (tilt, y, scale) = switch (state) {
      ForgeBustState.thinking => (-2.5, 2.0, 1.0),
      ForgeBustState.sleeping => (4.0, 5 + sin(t), .98),
      ForgeBustState.needsYou => (0.0, -2.0, 1.04),
      ForgeBustState.writing => (0.0, sin(6 * t), 1.01),
      _ => (0.0, breath, 1.0),
    };
    final dx = state == ForgeBustState.error && t < .75
        ? sin(t * 26) * exp(-6 * t) * .09
        : 0.0;
    canvas.translate(.5 + dx, .6 + y / 100);
    canvas.rotate(tilt * pi / 180);
    canvas.scale(scale);
    canvas.translate(-.5, -.6);
  }

  double sample(double x, double y) {
    final data = portrait.bytes;
    if (data != null) {
      final rows = data.length ~/ portrait.width;
      if (rows == 0) return 0;
      return data[(y * rows).floor() * portrait.width +
              (x * portrait.width).floor()] /
          255;
    }
    if (chip) {
      final inside = pow(x * 48 - 22.5, 2) + pow(y * 48 - 22.5, 2) < 324;
      return inside && pow(x * 48 - 36, 2) + pow(y * 48 - 36, 2) > 110.25
          ? 0.82
          : 0;
    }
    return bust(x, y);
  }

  double bust(double x, double y) {
    final u = x - .5;
    final head = u * u * 16 + pow((y - .36) * 3.4, 2);
    if (head > 1) {
      if (y > .57 && u.abs() < .12 + max(0, y - .66) * 1.5)
        return (1 - y) * 2.5;
      return 0;
    }
    final down =
        state == ForgeBustState.thinking || state == ForgeBustState.error;
    final eyeY = down ? 0.43 : .36;
    if ((u.abs() - .1).abs() < .055 &&
        (y - eyeY).abs() < (state == ForgeBustState.sleeping ? 0.008 : .025))
      return .06;
    final speaking = state == ForgeBustState.writing && sin(seconds * 8) > 0;
    if (u.abs() < .06 && (y - .53).abs() < (speaking ? 0.035 : .01)) return .12;
    return .93 - .5 * head;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width);
    pose(canvas);
    final (az, glow) = light();
    final dx = cos(az * pi / 180), dy = sin(az * pi / 180);
    final ink = Paint()..isAntiAlias = false;
    final grid = portrait.size.ceil().clamp(16, 128);
    final rows = chip ? grid : (grid * 1.2).round();
    if (chip && portrait.size < 64 && portrait.bytes == null) {
      final disc = Path()
        ..addOval(
          Rect.fromCircle(
            center: const Offset(22.5 / 48, 22.5 / 48),
            radius: 18 / 48,
          ),
        );
      final cut = Path()
        ..addOval(
          Rect.fromCircle(center: const Offset(.75, .75), radius: 10.5 / 48),
        );
      canvas.drawPath(
        Path.combine(PathOperation.difference, disc, cut),
        Paint()..color = ForgeColors.marble,
      );
    } else {
      drawPixels(canvas, ink, grid, rows, (dx, dy, glow));
    }
    if (chip)
      canvas.drawCircle(
        const Offset(36.5 / 48, 36.5 / 48),
        6.5 / 48 * (.92 + .1 * glow),
        ink
          ..color = accent
          ..isAntiAlias = true,
      );
    canvas.restore();
  }

  bool isEdge(double x, double y, double glow) {
    final next = x + .01 + glow * .055;
    return next >= 1 || sample(next, y) == 0;
  }

  double get brightness => switch (state) {
    ForgeBustState.error => .6,
    ForgeBustState.sleeping => .62 + .06 * sin(seconds),
    _ => 1,
  };
  void drawPixels(
    Canvas canvas,
    Paint ink,
    int grid,
    int rows,
    (double, double, double) light,
  ) {
    final (dx, dy, glow) = light;
    final lit =
        !chip &&
        {
          ForgeBustState.thinking,
          ForgeBustState.writing,
          ForgeBustState.needsYou,
        }.contains(state);
    final dim = brightness;
    for (var j = 0; j < rows; j++) {
      for (var i = 0; i < grid; i++) {
        final x = (i + .5) / grid, y = (j + .5) / rows;
        final gray = sample(x, y);
        if (gray == 0) continue;
        final intensity = gray * dim * (.8 + dx * (x - .5) + dy * (y - .5));
        final rim = lit && x > .5 && isEdge(x, y, glow);
        if (!rim && intensity <= (_bayer[(j % 4) * 4 + i % 4] + .5) / 16)
          continue;
        ink.color = rim ? accent : ForgeColors.marble;
        canvas.drawRect(
          Rect.fromLTWH(i / grid, j / grid, 1 / grid, 1 / grid),
          ink,
        );
      }
    }
  }

  (ForgeBustState, Color, bool, Uint8List?, int, double) get appearance =>
      (state, accent, reduced, portrait.bytes, portrait.width, portrait.size);
  @override
  bool shouldRepaint(_Marble old) => old.appearance != appearance;
}
