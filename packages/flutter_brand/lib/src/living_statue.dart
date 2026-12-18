import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'portrait.dart' show ForgeBustState;
import 'statue.dart';
import 'theme.dart' show forgeReducedMotion;
import 'tokens.g.dart';

/// Shared Hybrid C + A living marble relief bust widget.
///
/// Owns viewport visibility pausing, app lifecycle pausing, premultiplied
/// image caching, 0 fps resting states, one-shot completion beats, and
/// reduced-motion stillness.
class ForgeLivingStatue extends StatelessWidget {
  const ForgeLivingStatue({
    super.key,
    required this.surface,
    this.speakingSurface,
    required this.size,
    this.state = ForgeBustState.idle,
    this.marble = ForgeColors.marble,
    this.ember = ForgeColors.ember,
    this.hasAttentionCue = false,
    this.enabled = true,
    this.reducedMotion,
    this.label,
  });

  final ForgeStatueSurface surface;
  final ForgeStatueSurface? speakingSurface;
  final Size size;
  final ForgeBustState state;
  final Color marble;
  final Color ember;
  final bool hasAttentionCue;
  final bool enabled;
  final bool? reducedMotion;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final reduced = reducedMotion ?? forgeReducedMotion(context);
    final routeActive = ModalRoute.isCurrentOf(context) ?? true;
    final ticking =
        enabled && TickerMode.valuesOf(context).enabled && routeActive;
    final leaf = _LivingStatueLeaf(
      surface: surface,
      speakingSurface: speakingSurface,
      size: size,
      state: state,
      marble: marble,
      ember: ember,
      hasAttentionCue: hasAttentionCue,
      enabled: ticking,
      reduced: reduced,
    );
    if (label == null) {
      return ExcludeSemantics(
        child: SizedBox.fromSize(size: size, child: leaf),
      );
    }
    return Semantics(
      label: label,
      image: true,
      child: SizedBox.fromSize(size: size, child: leaf),
    );
  }
}

class _LivingStatueLeaf extends LeafRenderObjectWidget {
  const _LivingStatueLeaf({
    required this.surface,
    required this.speakingSurface,
    required this.size,
    required this.state,
    required this.marble,
    required this.ember,
    required this.hasAttentionCue,
    required this.enabled,
    required this.reduced,
  });

  final ForgeStatueSurface surface;
  final ForgeStatueSurface? speakingSurface;
  final Size size;
  final ForgeBustState state;
  final Color marble;
  final Color ember;
  final bool hasAttentionCue;
  final bool enabled;
  final bool reduced;

  @override
  RenderLivingStatue createRenderObject(BuildContext context) =>
      RenderLivingStatue(this);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderLivingStatue renderObject,
  ) {
    renderObject.update(this);
  }
}

/// RenderObject backing [ForgeLivingStatue].
///
/// Resting (`idle` and `sleeping`) busts never subscribe to the shared timer.
/// Active busts animate GPU transforms, gaze, and orbital ember smoothly while
/// reusing a bounded LRU of premultiplied shaded relief images.
class RenderLivingStatue extends RenderBox with WidgetsBindingObserver {
  RenderLivingStatue(this._view);

  _LivingStatueLeaf _view;
  final _cache = <(bool, int, int, int), ui.Image>{};
  final _pending = <(bool, int, int, int)>{};
  static const _cacheLimit = 16;
  static const _tickStep = Duration(milliseconds: 33); // ~30 fps smooth GPU rig
  static final _active = <RenderLivingStatue>{};
  static Timer? _timer;

  ui.Image? _image;
  (bool, int, int, int)? _renderedKey;
  int _generation = 0;
  VoidCallback? _unsubscribe;
  bool _visible = false;
  bool _foreground = false;
  bool _completing = false;
  Duration _time = Duration.zero;
  Duration _age = Duration.zero;
  int _tickCount = 0;
  final _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Exposed for deterministic tests verifying 0 fps idle and offscreen pause.
  int get tickCount => _tickCount;

  /// Whether this bust is currently subscribed to the shared animation clock.
  bool get isTicking => _active.contains(this);

  /// Whether the one-shot completion beat is currently playing.
  bool get isCompleting => _completing;

  @override
  bool get isRepaintBoundary => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_view.size);

  @override
  void performLayout() => size = computeDryLayout(constraints);

  static bool _isWorking(ForgeBustState state) =>
      state == ForgeBustState.thinking ||
      state == ForgeBustState.writing ||
      state == ForgeBustState.needsYou;

  static bool _appearanceChanged(_LivingStatueLeaf a, _LivingStatueLeaf b) =>
      !identical(a.surface, b.surface) ||
      !identical(a.speakingSurface, b.speakingSurface) ||
      a.marble != b.marble ||
      a.ember != b.ember;

  static bool _flagsChanged(_LivingStatueLeaf a, _LivingStatueLeaf b) =>
      a.reduced != b.reduced || a.hasAttentionCue != b.hasAttentionCue;

  void update(_LivingStatueLeaf next) {
    final old = _view;
    _view = next;
    final sizeChanged = old.size != next.size;
    final stateChanged = old.state != next.state;
    final cacheStale = _appearanceChanged(old, next);
    if (sizeChanged) markNeedsLayout();
    if (stateChanged) _handleStateChange(old.state, next.state);
    if (next.reduced) _completing = false;
    if (cacheStale) _clearCache();
    _sync();
    if (sizeChanged || stateChanged || cacheStale || _flagsChanged(old, next)) {
      markNeedsPaint();
    }
  }

  void _handleStateChange(ForgeBustState prev, ForgeBustState next) {
    _age = Duration.zero;
    _completing =
        !_view.reduced && _isWorking(prev) && next == ForgeBustState.idle;
  }

  bool get _shouldTick =>
      _foreground &&
      _visible &&
      _view.enabled &&
      ForgeStatueMotion.needsTick(
        state: _view.state,
        age: _age,
        reduced: _view.reduced,
        completing: _completing,
      );

  void _sync() {
    if (_shouldTick) {
      _active.add(this);
      _timer ??= Timer.periodic(_tickStep, (_) {
        for (final statue in _active.toList()) {
          statue._advance(_tickStep);
        }
      });
    } else if (_active.remove(this) && _active.isEmpty) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _advance(Duration dt) {
    _time += dt;
    _age += dt;
    _tickCount += 1;
    if (_completing && _age >= ForgeStatueMotion.completionDuration) {
      _completing = false;
    }
    _sync();
    markNeedsPaint();
  }

  void _composed(Layer layer) {
    _visible = attached && layer.attached;
    if (_visible) {
      var viewport = RenderAbstractViewport.maybeOf(this);
      while (_visible && viewport != null) {
        final bounds = MatrixUtils.transformRect(
          getTransformTo(viewport),
          paintBounds,
        );
        _visible = bounds.overlaps(viewport.paintBounds);
        viewport = RenderAbstractViewport.maybeOf(viewport.parent);
      }
    }
    _sync();
  }

  bool get _speakingNow {
    if (_view.reduced ||
        _view.state != ForgeBustState.writing ||
        _view.speakingSurface == null) {
      return false;
    }
    const talk = [1, 0, 1, 1, 0, 1, 0, 0];
    final beat = (_age.inMilliseconds ~/ 250) % talk.length;
    return talk[beat] == 1;
  }

  ForgeStatueLight _currentLight() {
    final compT = _completing
        ? (_age.inMicroseconds /
                  ForgeStatueMotion.completionDuration.inMicroseconds)
              .clamp(0.0, 1.0)
        : 0.0;
    return ForgeStatueMotion.lightFor(
      state: _view.state,
      timeSeconds: _time.inMicroseconds / 1e6,
      reduced: _view.reduced,
      completing: _completing,
      completionT: compT,
    );
  }

  (bool, int, int, int) _quantizedKey(ForgeStatueLight light) => (
    _speakingNow,
    (light.gain / 0.04).round(),
    (light.ember / 0.06).round(),
    (light.browBloom / 0.06).round(),
  );

  void _requestImage((bool, int, int, int) key, ForgeStatueLight light) {
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      _setImage(key, cached);
      return;
    }
    final surface = key.$1
        ? _view.speakingSurface ?? _view.surface
        : _view.surface;
    final sharedKey = (surface, _view.marble, _view.ember, _view.reduced, key);
    final shared = _SharedRelief.take(sharedKey);
    if (shared != null) {
      _cachePut(key, shared);
      _setImage(key, shared);
      return;
    }
    if (!_pending.add(key)) return;
    final gen = _generation;
    final bytes = renderForgeStatueReliefRgba(
      surface: surface,
      light: light,
      marble: _view.marble,
      ember: _view.ember,
    );
    ui.decodeImageFromPixels(
      bytes,
      surface.width,
      surface.height,
      ui.PixelFormat.rgba8888,
      (decoded) {
        _pending.remove(key);
        _SharedRelief.put(sharedKey, decoded);
        if (!attached || gen != _generation) {
          decoded.dispose();
          return;
        }
        _cachePut(key, decoded);
        if (_quantizedKey(_currentLight()) == key || _image == null) {
          _setImage(key, decoded);
          markNeedsPaint();
        }
      },
    );
  }

  void _setImage((bool, int, int, int) key, ui.Image next) {
    final prev = _image;
    _image = next;
    _renderedKey = key;
    if (prev != null &&
        !identical(prev, next) &&
        !_cache.values.any((c) => identical(c, prev))) {
      prev.dispose();
    }
  }

  void _cachePut((bool, int, int, int) key, ui.Image next) {
    final existing = _cache.remove(key);
    if (existing != null &&
        !identical(existing, next) &&
        !identical(existing, _image)) {
      existing.dispose();
    }
    _cache[key] = next;
    while (_cache.length > _cacheLimit) {
      final evict = _cache.keys
          .where((k) => !identical(_cache[k], _image))
          .firstOrNull;
      if (evict == null) break;
      _cache.remove(evict)?.dispose();
    }
  }

  void _clearCache() {
    _generation += 1;
    _pending.clear();
    _renderedKey = null;
    final displayed = _image;
    _image = null;
    var disposed = false;
    for (final img in _cache.values) {
      if (identical(img, displayed)) disposed = true;
      img.dispose();
    }
    _cache.clear();
    if (displayed != null && !disposed) displayed.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _unsubscribe ??= context.addCompositionCallback(_composed);
    final light = _currentLight();
    final key = _quantizedKey(light);
    if (key != _renderedKey || _image == null) _requestImage(key, light);

    final motion = ForgeStatueMotion.sample(
      state: _view.state,
      age: _age,
      time: _time,
      reduced: _view.reduced,
      completing: _completing,
      hasAttentionCue: _view.hasAttentionCue,
    );
    final activeSurface = key.$1
        ? _view.speakingSurface ?? _view.surface
        : _view.surface;
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    paintForgeStatueBackdrop(
      canvas,
      size,
      motion,
      _view.ember,
      reduced: _view.reduced,
    );
    _paintBustLayer(canvas, motion, activeSurface.eyesNorm);
    paintForgeStatueForeground(
      canvas,
      size,
      activeSurface.eyesNorm,
      motion,
      _view.ember,
      reduced: _view.reduced,
      includeGaze: false,
    );
    canvas.restore();
  }

  void _paintBustLayer(
    Canvas canvas,
    ForgeStatueTransform motion,
    List<Offset> eyesNorm,
  ) {
    final img = _image;
    if (img == null) return;
    canvas.save();
    final pivotX = size.width * 0.5;
    final pivotY = size.height * 0.85;
    canvas.translate(
      pivotX + motion.tx * size.width,
      pivotY + motion.ty * size.height,
    );
    if (motion.angleDeg != 0) canvas.rotate(motion.angleDeg * math.pi / 180);
    if (motion.sx != 1 || motion.sy != 1) canvas.scale(motion.sx, motion.sy);
    canvas.translate(-pivotX, -pivotY);
    final src = Rect.fromLTWH(
      0,
      0,
      img.width.toDouble(),
      img.height.toDouble(),
    );
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(img, src, dst, _paint);
    paintForgeStatueGaze(canvas, size, eyesNorm, motion);
    canvas.restore();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    _sync();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    WidgetsBinding.instance.addObserver(this);
    didChangeAppLifecycleState(
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed,
    );
    markNeedsPaint();
  }

  @override
  void detach() {
    WidgetsBinding.instance.removeObserver(this);
    _visible = false;
    _sync();
    _unsubscribe?.call();
    _unsubscribe = null;
    super.detach();
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    _visible = false;
    _sync();
    _clearCache();
    super.dispose();
  }
}

typedef _ReliefKey = (
  ForgeStatueSurface,
  Color,
  Color,
  bool,
  (bool, int, int, int),
);

/// Shaded relief images shared by every statue. A bust that mounts again, a
/// row that scrolls back in, or a second bust of the same bot reuses the
/// relief instead of shading it again on the UI thread. Each statue owns a
/// clone, so eviction here never disposes an image on screen.
abstract final class _SharedRelief {
  static const _byteLimit = 24 << 20;
  // Each entry also keeps its surface alive, so the count stays bounded too.
  static const _entryLimit = 64;
  static final _images = <_ReliefKey, ui.Image>{};
  static int _bytes = 0;
  // Listens only while reliefs are kept, even when no statue is mounted.
  static final _pressure = _ReliefPressure();
  static bool _listening = false;

  static int _sizeOf(ui.Image image) => image.width * image.height * 4;

  static ui.Image? take(_ReliefKey key) {
    final image = _images.remove(key);
    if (image == null) return null;
    _images[key] = image;
    return image.clone();
  }

  static void put(_ReliefKey key, ui.Image image) {
    if (_sizeOf(image) > _byteLimit) return;
    final old = _images.remove(key);
    if (old != null) {
      _bytes -= _sizeOf(old);
      old.dispose();
    }
    _images[key] = image.clone();
    _bytes += _sizeOf(image);
    if (!_listening) {
      WidgetsBinding.instance.addObserver(_pressure);
      _listening = true;
    }
    while (_bytes > _byteLimit || _images.length > _entryLimit) {
      final evicted = _images.remove(_images.keys.first)!;
      _bytes -= _sizeOf(evicted);
      evicted.dispose();
    }
  }

  static void clear() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _bytes = 0;
    if (_listening) {
      WidgetsBinding.instance.removeObserver(_pressure);
      _listening = false;
    }
  }
}

final class _ReliefPressure with WidgetsBindingObserver {
  @override
  void didHaveMemoryPressure() => _SharedRelief.clear();
}

/// Drops the shaded reliefs that statues share, for tests and low memory.
@visibleForTesting
void clearSharedForgeStatueReliefs() => _SharedRelief.clear();
