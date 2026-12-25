import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'decision.dart';
import 'theme.dart';
import 'tokens.g.dart';

const _corners = BorderRadius.all(Radius.circular(ForgeRadii.command));
const _pill = BorderRadius.all(Radius.circular(ForgeRadii.pill));

/// Equal-width choices with a travelling marble fill or underline.
class ForgeElasticSelector extends StatelessWidget {
  const ForgeElasticSelector({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.underline = false,
    this.scale = ForgeControlScale.original,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onChanged;
  final bool underline;
  final ForgeControlScale scale;

  BorderRadius get _radius => underline ? _corners : _pill;

  // Let long translations and large system text wrap without shrinking hits.
  Widget _labels(Color color) {
    final style = ForgeTheme.label.copyWith(fontSize: scale.fontSize - 1);
    return Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Container(
              alignment: Alignment.center,
              constraints: const BoxConstraints(
                minHeight: ForgeSpacing.touchTargetMin,
              ),
              padding: const EdgeInsets.all(ForgeSpacing.xs),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: style.copyWith(color: color),
              ),
            ),
          ),
      ],
    );
  }

  Widget _indicator(BuildContext context) {
    final count = labels.length;
    final reduced = forgeReducedMotion(context);
    final target = Rect.fromLTWH(selectedIndex / count, 0, 1 / count, 1);
    return TweenAnimationBuilder<Rect>(
      key: ValueKey((count, reduced)),
      tween: _Stretch(target),
      duration: forgeDuration(context, ForgeTheme.of(context).state),
      builder: (context, rect, child) => ClipRRect(
        clipper: _Selection(rect, Directionality.of(context), underline),
        child: child,
      ),
      child: ColoredBox(
        color: ForgeColors.marble,
        child: underline
            ? null
            : ExcludeSemantics(child: _labels(ForgeColors.onMarble)),
      ),
    );
  }

  Widget _option(int i, String label) {
    final radius = _radius;
    return Semantics(
      button: true,
      label: label,
      selected: i == selectedIndex,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: radius,
          hoverColor: ForgeColors.hairline,
          focusColor: Colors.transparent,
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed)
                ? ForgeColors.muted.withValues(alpha: .3)
                : null,
          ),
          onTap: onChanged == null ? null : () => onChanged!(i),
          child: _FocusOutline(
            radius: radius,
            dark: !underline && i == selectedIndex,
          ),
        ),
      ),
    );
  }

  Widget _track(BuildContext context) => Material(
    color: underline ? Colors.transparent : ForgeTheme.of(context).surface2,
    borderRadius: _radius,
    child: Stack(
      children: [
        ExcludeSemantics(
          child: _labels(underline ? ForgeColors.ink : ForgeColors.muted),
        ),
        Positioned.fill(child: _indicator(context)),
        Positioned.fill(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, label) in labels.indexed)
                Expanded(child: _option(i, label)),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    assert(selectedIndex >= 0 && selectedIndex < labels.length);
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.max(
          box.hasBoundedWidth ? box.maxWidth : 0.0,
          labels.length * ForgeSpacing.touchTargetMin,
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: width, child: _track(context)),
        );
      },
    );
  }
}

// Each reversal starts at the currently painted bounds.
class _Stretch extends Tween<Rect> {
  _Stretch(Rect target) : super(begin: target, end: target);
  @override
  Rect lerp(double t) {
    final lead = Curves.easeOutCubic.transform(t);
    final trail = Curves.easeInOutCubic.transform(t);
    final forward = end!.center.dx > begin!.center.dx;
    return Rect.fromLTRB(
      Rect.lerp(begin, end, forward ? trail : lead)!.left,
      0,
      Rect.lerp(begin, end, forward ? lead : trail)!.right,
      1,
    );
  }
}

class _Selection extends CustomClipper<RRect> {
  const _Selection(this.bounds, this.direction, this.underline);
  final Rect bounds;
  final TextDirection direction;
  final bool underline;
  @override
  RRect getClip(Size size) {
    final left = direction == TextDirection.ltr
        ? bounds.left
        : 1 - bounds.right;
    final inset = underline ? ForgeSpacing.md : 0.0;
    return _pill.toRRect(
      Rect.fromLTWH(
        left * size.width + inset,
        underline ? size.height - 2 : 0,
        bounds.width * size.width - 2 * inset,
        underline ? 2 : size.height,
      ),
    );
  }

  @override
  bool shouldReclip(_Selection old) =>
      bounds != old.bounds ||
      direction != old.direction ||
      underline != old.underline;
}

class _FocusOutline extends StatelessWidget {
  const _FocusOutline({required this.radius, this.dark = false});
  final BorderRadius radius;
  final bool dark;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      border: Focus.of(context).hasFocus
          ? Border.all(
              color: dark ? ForgeColors.brandBlack : ForgeColors.marble,
              width: ForgeFocus.width,
            )
          : null,
    ),
  );
}

/// A single switch target, including its label. The fill starts at the tap.
class ForgeSwitchRow extends StatefulWidget {
  const ForgeSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.leading,
    this.subtitle,
    this.scale = ForgeControlScale.original,
  });
  final String label;

  /// A decorative icon. The row handles all input and accessibility.
  final Widget? leading;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final ForgeControlScale scale;
  @override
  State<ForgeSwitchRow> createState() => _SwitchRowState();
}

class _SwitchRowState extends State<ForgeSwitchRow> {
  Offset? point;
  Offset? origin;
  bool? waveTarget;

  @override
  void didUpdateWidget(ForgeSwitchRow old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      // Reverse the visible disc in place if another tap interrupts it.
      // Swapping the paint colors mid-wave would flash the whole row.
      if (waveTarget == null) {
        origin = point;
        waveTarget = widget.value;
      }
      point = null;
    }
  }

  Widget _label() {
    final title = Text(
      widget.label,
      style: TextStyle(fontSize: widget.scale.fontSize),
    );
    final subtitle = widget.subtitle;
    if (subtitle == null) return title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        Text(
          subtitle,
          style: ForgeTheme.label.copyWith(
            fontWeight: FontWeight.w400,
            color: ForgeColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _contents() => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: widget.scale.gap,
      vertical: widget.scale.gap - ForgeSpacing.md,
    ),
    child: Row(
      children: [
        if (widget.leading case final icon?) ...[
          ExcludeFocus(
            child: ExcludeSemantics(child: IgnorePointer(child: icon)),
          ),
          const SizedBox(width: ForgeSpacing.sm),
        ],
        Expanded(
          child: Padding(
            padding: widget.scale == ForgeControlScale.compact
                ? const EdgeInsets.symmetric(vertical: ForgeSpacing.xs)
                : EdgeInsets.zero,
            child: _label(),
          ),
        ),
        const SizedBox(width: ForgeSpacing.sm),
        ExcludeFocus(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: ForgeMarbleToggle(
                label: widget.label,
                value: widget.value,
                onChanged: widget.onChanged,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _interaction(bool enabled) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      onTapDown: (details) => point = details.localPosition,
      onTapCancel: () => point = null,
      onTap: enabled ? () => widget.onChanged!(!widget.value) : null,
      focusColor: Colors.transparent,
      hoverColor: ForgeColors.hairline,
      child: Stack(
        children: [
          _contents(),
          const Positioned.fill(
            child: IgnorePointer(child: _FocusOutline(radius: _corners)),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = ForgeTheme.of(context);
    final enabled = widget.onChanged != null;
    final reduced = forgeReducedMotion(context);
    if (reduced) waveTarget = null;
    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      child: ClipRRect(
        borderRadius: _corners,
        child: Stack(
          children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(reduced),
                duration: forgeDuration(context, theme.state),
                curve: ForgeMotion.easeForge,
                tween: Tween(end: widget.value ? 1.0 : 0.0),
                onEnd: () => waveTarget = null,
                builder: (context, t, _) => CustomPaint(
                  painter: _Wave(
                    origin,
                    theme.ground,
                    theme.surface1,
                    t,
                    waveTarget ?? widget.value,
                  ),
                ),
              ),
            ),
            _interaction(enabled),
          ],
        ),
      ),
    );
  }
}

class _Wave extends CustomPainter {
  const _Wave(this.point, this.off, this.on, this.t, this.forward);
  final Offset? point;
  final Color off, on;
  final double t;
  final bool forward;
  @override
  void paint(Canvas canvas, Size size) {
    final center = point ?? size.center(Offset.zero);
    final far = Offset(
      math.max(center.dx, size.width - center.dx),
      math.max(center.dy, size.height - center.dy),
    );
    canvas.drawRect(Offset.zero & size, Paint()..color = forward ? off : on);
    canvas.drawCircle(
      center,
      far.distance * (forward ? t : 1 - t),
      Paint()..color = forward ? on : off,
    );
  }

  @override
  bool shouldRepaint(_Wave old) =>
      (old.t, old.point, old.forward, old.on, old.off) !=
      (t, point, forward, on, off);
}

/// One ring for every wait. With a [value] it shows how much is done, and a
/// finished one draws a check. Without a [value] a short arc turns until the
/// work ends. Under reduced motion the arc stands still, so say in words what
/// is loading when the wait can be long.
class ForgeProgressRing extends StatelessWidget {
  const ForgeProgressRing({
    super.key,
    this.value,
    this.size = 46,
    this.label,
    this.child,
  }) : assert(value == null || (value >= 0 && value <= 1));

  /// Null while nobody knows how much is left.
  final double? value;

  /// 46 for a transfer, 28 for a page or a section, 20 inside a row or button.
  final double size;

  /// What a screen reader hears. Leave null when visible text says it.
  final String? label;

  /// A small mark or action in the middle, such as cancel.
  final Widget? child;

  double get _stroke => (size * 3 / 46).clamp(2, 3).toDouble();

  Widget _line(BuildContext context) {
    final track = ForgeTheme.of(context).group;
    if (value == null) {
      final arc = _Turning(stroke: _stroke, track: track);
      return label == null
          ? ExcludeSemantics(child: arc)
          : Semantics(container: true, label: label, child: arc);
    }
    return CircularProgressIndicator(
      value: value,
      semanticsLabel: label,
      strokeWidth: _stroke,
      backgroundColor: track,
      color: ForgeColors.marble,
      constraints: const BoxConstraints(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = forgeReducedMotion(context);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: _line(context)),
          if (value != 1 && child != null) child!,
          if (value == 1)
            TweenAnimationBuilder<double>(
              key: ValueKey(reduced),
              tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
              duration: forgeDuration(context, ForgeTheme.of(context).panel),
              curve: Curves.easeOutCubic,
              builder: (_, t, _) => SizedBox.square(
                dimension: size * 28 / 46,
                child: FittedBox(
                  child: CustomPaint(
                    size: const Size.square(28),
                    painter: _Check(t),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Turning extends StatefulWidget {
  const _Turning({required this.stroke, required this.track});
  final double stroke;
  final Color track;
  @override
  State<_Turning> createState() => _TurningState();
}

class _TurningState extends State<_Turning>
    with SingleTickerProviderStateMixin {
  // One steady turn. A loop, not a transition, so it has no motion token.
  late final turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (forgeReducedMotion(context)) {
      turn.value = 0;
    } else if (!turn.isAnimating) {
      turn.repeat();
    }
  }

  @override
  void dispose() {
    turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _Arc(turn, widget.stroke, widget.track)),
  );
}

class _Arc extends CustomPainter {
  _Arc(this.turn, this.stroke, this.track) : super(repaint: turn);
  final Animation<double> turn;
  final double stroke;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawOval(rect, line);
    canvas.drawArc(
      rect,
      math.pi * (2 * turn.value - .5),
      math.pi / 2,
      false,
      line..color = ForgeColors.marble,
    );
  }

  @override
  bool shouldRepaint(_Arc old) => old.stroke != stroke || old.track != track;
}

// The package does not require hosts to bundle Material Icons.
class _Check extends CustomPainter {
  const _Check(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    const start = Offset(5, 14);
    const corner = Offset(11, 20);
    const end = Offset(23, 8);
    final stroke = Paint()
      ..color = ForgeColors.marble
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      start,
      Offset.lerp(start, corner, math.min(1.0, 3 * t))!,
      stroke,
    );
    if (t > 1 / 3) {
      canvas.drawLine(
        corner,
        Offset.lerp(corner, end, (3 * t - 1) / 2)!,
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_Check old) => old.t != t;
}
