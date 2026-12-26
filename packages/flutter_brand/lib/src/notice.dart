import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'controls.dart';
import 'interactive.dart';
import 'tokens.g.dart';

enum _Kind { empty, error, offline }

/// What a place says when it has nothing to show, failed or lost the network.
///
/// The error and the offline notice stay in the place of the content, on one
/// line that wraps at large text. The empty one is centered.
class ForgeNotice extends StatelessWidget {
  /// Nothing here yet. [action] is the clear way to add the first item.
  const ForgeNotice.empty(
    this.message, {
    super.key,
    this.detail,
    String? action,
    VoidCallback? onAction,
  }) : assert((action == null) == (onAction == null)),
       _kind = _Kind.empty,
       _label = action,
       _onPressed = onAction,
       busy = false;

  /// The plain cause and a direct retry. While [busy], the ring takes the place
  /// of the icon and the button waits.
  const ForgeNotice.error(
    this.message, {
    super.key,
    required String retry,
    required VoidCallback onRetry,
    this.busy = false,
  }) : _kind = _Kind.error,
       _label = retry,
       _onPressed = onRetry,
       detail = null;

  /// No network. This is not a failure of the app, so it stays quiet.
  const ForgeNotice.offline(this.message, {super.key})
    : _kind = _Kind.offline,
      _label = null,
      _onPressed = null,
      detail = null,
      busy = false;

  final String message;

  /// One line with the next step.
  final String? detail;
  final bool busy;
  final _Kind _kind;
  final String? _label;
  final VoidCallback? _onPressed;

  Widget? get _button => _label == null
      ? null
      : ForgeButton(
          label: _label,
          style: ForgeButtonStyle.secondary,
          size: ForgeButtonSize.compact,
          onPressed: busy ? null : _onPressed,
        );

  Widget _empty() => Center(
    child: Padding(
      padding: const EdgeInsets.all(ForgeSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: ForgeAppScale.rowTitle.copyWith(color: ForgeColors.ink),
          ),
          if (detail case final detail?)
            Padding(
              padding: const EdgeInsets.only(top: ForgeSpacing.xs),
              child: Text(
                detail,
                textAlign: TextAlign.center,
                style: ForgeAppScale.preview.copyWith(color: ForgeColors.muted),
              ),
            ),
          if (_button case final button?)
            Padding(
              padding: const EdgeInsets.only(top: ForgeSpacing.lg),
              child: button,
            ),
        ],
      ),
    ),
  );

  Widget _line(BuildContext context) {
    final failed = _kind == _Kind.error;
    final size = MediaQuery.textScalerOf(context).scale(18);
    // A wide Wrap keeps the button beside short text and under long text.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: ForgeSpacing.md,
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ForgeSpacing.sm,
            children: [
              busy
                  ? ForgeProgressRing(size: size)
                  : CustomPaint(
                      size: Size.square(size),
                      painter: _Mark(
                        failed ? ForgeStatus.failed.color : ForgeColors.muted,
                        offline: !failed,
                      ),
                    ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: ForgeSpacing.sm,
                  ),
                  child: Text(
                    message,
                    style: ForgeAppScale.body.copyWith(
                      color: failed ? ForgeColors.ink : ForgeColors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ?_button,
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      _kind == _Kind.empty ? _empty() : _line(context);
}

// The package does not require hosts to bundle an icon font.
class _Mark extends CustomPainter {
  const _Mark(this.color, {required this.offline});
  final Color color;
  final bool offline;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (!offline) {
      canvas.drawLine(const Offset(7, 7), const Offset(17, 17), line);
      canvas.drawLine(const Offset(17, 7), const Offset(7, 17), line);
      return;
    }
    const center = Offset(12, 18.5);
    for (final radius in const [5.0, 9.5, 14.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi * .75,
        math.pi / 2,
        false,
        line,
      );
    }
    canvas.drawCircle(center, .6, line);
    canvas.drawLine(const Offset(4, 3.5), const Offset(20, 20.5), line);
  }

  @override
  bool shouldRepaint(_Mark old) => old.color != color || old.offline != offline;
}
