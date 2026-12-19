import 'dart:math' as m;
import 'dart:ui' show PictureRecorder;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'theme.dart' show forgeReducedMotion;
part 'fennec/cast.dart';
part 'fennec/elastic.dart';
part 'fennec/light.dart';
part 'fennec/pigment.dart';
part 'fennec/trails.dart';

/// Suggested coat and marking colors. Apps can also supply custom colors.
const forgeFennecColors = [
  Color(0xffff9441),
  Color(0xffffce52),
  Color(0xff61dbab),
  Color(0xff68deec),
  Color(0xff719fff),
  Color(0xffaf89ff),
  Color(0xffff82ad),
  Color(0xffe6dfd4),
  Colors.white,
  Color(0xff252329),
];

/// Store the name, not the numeric index, for a character choice.
enum ForgeFennecCharacter {
  caliope('Calíope', 0, 2800, 2600),
  eco('Eco', 3, 1980, 2020),
  pixel('Pixel', 4, 1840, 2120),
  iris('Íris', 5, 3200, 1990),
  brotinho('Brotinho', 2, 3600, 2150),
  orion('Órion', 4, 4000, 2120),
  coroa('Coroa', 1, 3400, 1920),
  raio('Raio', 0, 1660, 1520),
  lua('Lua', 5, 4400, 2480),
  flora('Flora', 6, 3280, 2210),
  astra('Astra', 1, 3050, 1990),
  radar('Radar', 2, 2500, 1820),
  bulldog('Bulldog', 8, 3700, 2180);

  const ForgeFennecCharacter(
    this.label,
    this._coat,
    this._period,
    this._signature,
  );
  final String label;
  final int _coat, _period, _signature;
  Color get primary => forgeFennecColors[_coat];
  Color get secondary => forgeFennecColors.last;
}

enum ForgeFennecState {
  idle,
  listening,
  attention,
  thinking,
  writing,
  speaking,
  error,
  sleeping,
  success;

  bool get _continuous => switch (this) {
    listening || thinking || writing || speaking => true,
    _ => false,
  };
}

/// Animated assistant artwork. Use compact for icons and animate: false for
/// static picker tiles. The parent supplies localized status semantics.
class ForgeFennec extends StatefulWidget {
  const ForgeFennec({
    super.key,
    required this.character,
    this.state = ForgeFennecState.idle,
    this.size = const Size(120, 96),
    this.primary,
    this.secondary,
    this.compact = false,
    this.animate = true,
  });

  final ForgeFennecCharacter character;
  final ForgeFennecState state;
  final Size size;
  final Color? primary, secondary;
  final bool compact, animate;

  @override
  State<ForgeFennec> createState() => _ForgeFennecState();
}

class _ForgeFennecState extends State<ForgeFennec>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  bool _visible = false;
  late final AppLifecycleListener _lifecycle;
  late final _frames = ValueNotifier(_frame);
  bool _enabled = false;
  double _exitPhase = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _schedule());
  }

  Duration _last = Duration.zero;
  double _phase = 0;
  double _age = 0;
  double _gesture = 1;
  late List<double> _from = _pose(widget.state);
  late List<double> _to = _from;

  static List<double> _pose(ForgeFennecState state) =>
      List.generate(8, (i) => i + 1 == state.index ? 1.0 : 0.0);

  List<double> get _weights {
    if (_age >= 260 || identical(_from, _to)) return _to;
    final mix = Curves.easeInOutCubic.transform(_age / 260);
    return List.generate(8, (i) => _from[i] + (_to[i] - _from[i]) * mix);
  }

  _Frame get _frame => (phase: _phase, gesture: _gesture, weights: _weights);

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1000;
    _last = elapsed;
    _age += dt;
    _gesture = m.min(1, _gesture + dt / widget.character._signature);
    if (widget.state._continuous) {
      _phase = (_phase + dt / widget.character._period) % 1;
    } else {
      final mix = Curves.easeInOutCubic.transform((_age / 260).clamp(0, 1));
      _phase = _exitPhase * (1 - mix);
    }
    _frames.value = _frame;
    if (!widget.state._continuous && _gesture >= 1 && _age >= 260) {
      _ticker.stop();
    }
  }

  void _start() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _sync({required bool enter}) {
    if (!_enabled || !widget.animate) {
      _ticker.stop();
      _gesture = 1;
      _phase = 0;
      _from = _to;
      _exitPhase = 0;
      _frames.value = _frame;
      return;
    }
    if (enter &&
        !widget.compact &&
        widget.state != ForgeFennecState.idle &&
        widget.state != ForgeFennecState.sleeping) {
      _gesture = 0;
    }
    _frames.value = _frame;
    _schedule();
  }

  void _schedule() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final foreground =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (!_enabled || !widget.animate || !_visible || !foreground) {
      _ticker.stop();
      return;
    }
    if (widget.state._continuous ||
        _gesture < 1 ||
        _age < 260 && !identical(_from, _to)) {
      _start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled =
        !forgeReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    if (_enabled == enabled) return;
    _enabled = enabled;
    _sync(enter: enabled);
  }

  @override
  void didUpdateWidget(ForgeFennec oldWidget) {
    super.didUpdateWidget(oldWidget);
    final replaced =
        oldWidget.character != widget.character ||
        oldWidget.compact != widget.compact;
    if (replaced || oldWidget.state != widget.state) {
      _from = _weights;
      _to = _pose(widget.state);
      _age = 0;
      _exitPhase = replaced ? 0 : _phase;
      if (replaced) {
        _phase = 0;
        _gesture = 1;
        _from = _to;
      }
    }
    _sync(
      enter:
          replaced ||
          !oldWidget.animate ||
          (oldWidget.state != widget.state && _gesture >= 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drawing = CustomPaint(
      size: widget.size,
      painter: _FennecPainter(widget, _frames),
    );
    if (!widget.animate) return RepaintBoundary(child: drawing);
    return _FennecViewport(
      onVisible: (visible) {
        if (_visible == visible || !mounted) return;
        _visible = visible;
        _schedule();
      },
      child: drawing,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker.dispose();
    _frames.dispose();
    super.dispose();
  }
}

typedef _Frame = ({double phase, double gesture, List<double> weights});

class _FennecPainter extends CustomPainter {
  _FennecPainter(this.config, this.frames) : super(repaint: frames);
  final ForgeFennec config;
  final ValueNotifier<_Frame> frames;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final frame = frames.value;
    final character = config.character;
    _Drawing(
      character.index,
      config.primary ?? character.primary,
      config.secondary ?? character.secondary,
      frame.phase,
      frame.gesture,
      frame.weights,
      config.compact,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_FennecPainter old) =>
      config.character != old.config.character ||
      config.primary != old.config.primary ||
      config.secondary != old.config.secondary ||
      config.compact != old.config.compact;
}

// Observe the composited layer even when a scroll only moves a cached image.
class _FennecViewport extends SingleChildRenderObjectWidget {
  const _FennecViewport({required this.onVisible, required super.child});
  final ValueChanged<bool> onVisible;

  @override
  _FennecLayer createRenderObject(BuildContext context) =>
      _FennecLayer(onVisible);

  @override
  void updateRenderObject(BuildContext context, _FennecLayer renderObject) {
    renderObject.onVisible = onVisible;
  }
}

class _FennecLayer extends RenderProxyBox {
  _FennecLayer(this.onVisible);
  ValueChanged<bool> onVisible;
  VoidCallback? _unsubscribe;

  @override
  bool get isRepaintBoundary => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    _unsubscribe ??= context.addCompositionCallback(_composed);
    super.paint(context, offset);
  }

  void _composed(Layer layer) {
    var visible = attached && layer.attached && !paintBounds.isEmpty;
    var viewport = RenderAbstractViewport.maybeOf(this);
    while (visible && viewport != null) {
      final bounds = MatrixUtils.transformRect(
        getTransformTo(viewport),
        paintBounds,
      );
      visible = bounds.overlaps(viewport.paintBounds);
      viewport = RenderAbstractViewport.maybeOf(viewport.parent);
    }
    onVisible(visible);
  }

  @override
  void detach() {
    _unsubscribe?.call();
    _unsubscribe = null;
    onVisible(false);
    super.detach();
  }
}
