import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'theme.dart';
import 'tokens.g.dart';

enum ForgeButtonStyle { primary, secondary, ember, circle, approval }

enum ForgeButtonSize { standard, compact, stage }

class ForgeButton extends StatefulWidget {
  const ForgeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = ForgeButtonStyle.primary,
    this.size = ForgeButtonSize.standard,
    this.icon,
    this.loading = false,
    this.scale,
    this.loadingLabel = 'Loading',
    this.focusNode,
    this.autofocus = false,
  }) : assert(style != ForgeButtonStyle.circle || icon != null);
  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;

  /// Opt in to soft corners, scaled type, padding and hover feedback.
  /// Leave null to keep the existing button style and sizing.
  final ForgeControlScale? scale;
  final ForgeButtonStyle style;
  final ForgeButtonSize size;
  final bool loading, autofocus;

  /// What a screen reader hears while [loading]; apps pass their own language.
  final String loadingLabel;
  final FocusNode? focusNode;
  @override
  State<ForgeButton> createState() => _ButtonState();
}

class _ButtonState extends State<ForgeButton> {
  final states = WidgetStatesController();
  final feedback = ValueNotifier(<WidgetState>{});
  @override
  void initState() {
    super.initState();
    states.addListener(_updateFeedback);
  }

  void _updateFeedback() {
    // FilledButton can update its disabled state while building.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) feedback.value = states.value.toSet();
      });
    } else {
      feedback.value = states.value.toSet();
    }
  }

  @override
  void dispose() {
    states.dispose();
    feedback.dispose();
    super.dispose();
  }

  double get _height => switch (widget.size) {
    ForgeButtonSize.standard =>
      widget.style == ForgeButtonStyle.approval
          ? ForgeSpacing.approvalCtaHeight
          : ForgeSpacing.touchTargetMin,
    ForgeButtonSize.stage => ForgeBrasaEditorial.stageHeight,
    ForgeButtonSize.compact =>
      widget.style == ForgeButtonStyle.secondary
          ? ForgeBrasaEditorial.secondaryHeight
          : ForgeBrasaEditorial.primaryHeight,
  };

  Size _minimumSize(bool circle, bool compact, ForgeControlScale? soft) {
    const target = ForgeSpacing.touchTargetMin;
    if (circle) return const Size.square(target);
    if (soft == null) return Size(compact ? target : _height, _height);
    final height = soft == ForgeControlScale.compact
        ? ForgeDensity.compact.controlHeight
        : ForgeBrasaEditorial.primaryHeight;
    return Size(2 * target, height);
  }

  OutlinedBorder _shape(bool circle, ForgeControlScale? soft) {
    if (circle) return const CircleBorder();
    if (soft == null) return const StadiumBorder();
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ForgeRadii.command),
    );
  }

  ButtonStyle _buttonStyle(BuildContext context, bool circle) {
    final soft = circle ? null : widget.scale;
    final compact =
        !circle && (widget.size != ForgeButtonSize.standard || soft != null);
    final theme = ForgeTheme.of(context);
    final (bg, fg) = switch (widget.style) {
      ForgeButtonStyle.ember => (ForgeColors.ember, ForgeColors.onEmber),
      ForgeButtonStyle.secondary ||
      ForgeButtonStyle.circle => (theme.surface2, ForgeColors.ink),
      _ => (ForgeColors.marble, ForgeColors.onMarble),
    };
    return FilledButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      disabledForegroundColor: ForgeColors.muted,
      disabledBackgroundColor: theme.surface2,
      minimumSize: _minimumSize(circle, compact, soft),
      visualDensity: compact ? VisualDensity.standard : null,
      tapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
      textStyle: compact
          ? ForgeTheme.label.copyWith(
              fontSize: soft?.fontSize ?? 14,
              fontWeight: FontWeight.w600,
            )
          : null,
      padding: circle
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(
              horizontal: soft?.gap ?? ForgeSpacing.lg,
              vertical: compact ? ForgeSpacing.xs : ForgeSpacing.sm,
            ),
      shape: _shape(circle, soft),
      animationDuration: soft == null
          ? forgeDuration(context, theme.state)
          : Duration.zero,
      overlayColor: Colors.transparent,
      // The button draws its own focus ring; ignore an app theme's side.
      side: BorderSide.none,
    );
  }

  Widget _loadingBar(bool reduced) => Positioned.fill(
    child: IgnorePointer(
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: StadiumBorder()),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(left: 14, right: 14, bottom: 4),
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: reduced ? 0.5 : null,
                color: ForgeColors.marble,
                minHeight: 2,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final circle = widget.style == ForgeButtonStyle.circle;
    final reduced = forgeReducedMotion(context);
    final button = FilledButton(
      statesController: states,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onPressed: widget.loading ? null : widget.onPressed,
      style: _buttonStyle(context, circle),
      child: circle
          ? Semantics(
              label: widget.label,
              excludeSemantics: true,
              child: widget.icon,
            )
          : Text(widget.label, textAlign: TextAlign.center),
    );
    final content = Semantics(
      liveRegion: widget.loading,
      value: widget.loading ? widget.loadingLabel : null,
      child: ValueListenableBuilder(
        valueListenable: feedback,
        child: button,
        builder: (context, value, child) {
          const edge = -(ForgeFocus.width + ForgeFocus.offset);
          final down = value.contains(WidgetState.pressed) && !reduced;
          return Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              AnimatedScale(
                scale: down
                    ? 0.94
                    : !reduced &&
                          widget.scale != null &&
                          value.contains(WidgetState.hovered)
                    ? 1.04
                    : 1,
                duration: reduced
                    ? Duration.zero
                    : widget.scale != null && !down
                    ? ForgeTheme.of(context).state
                    : ForgeMotion.press,
                curve: widget.scale != null && !down
                    ? Curves.easeOutBack
                    : ForgeMotion.easeForge,
                child: child,
              ),
              if (value.contains(WidgetState.focused))
                Positioned.fill(
                  left: edge,
                  right: edge,
                  top: edge,
                  bottom: edge,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(ForgeRadii.focus),
                        border: Border.all(
                          width: ForgeFocus.width,
                          color: ForgeColors.marble,
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.loading) _loadingBar(reduced),
            ],
          );
        },
      ),
    );
    if (circle ||
        (widget.size == ForgeButtonSize.standard && widget.scale == null)) {
      return content;
    }
    // Keep focus and loading aligned to the paint, but expose the entire target.
    final target = _TapTarget(child: content);
    return MergeSemantics(child: target);
  }
}

class _TapTarget extends SingleChildRenderObjectWidget {
  const _TapTarget({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTapTarget();
}

class _RenderTapTarget extends RenderShiftedBox {
  _RenderTapTarget() : super(null);

  static const minimum = ForgeSpacing.touchTargetMin;

  BoxConstraints _inner(BoxConstraints outer) => outer.copyWith(minHeight: 0);

  Size _target(BoxConstraints outer, Size paint) => outer.constrain(
    Size(
      paint.width.clamp(minimum, double.infinity),
      paint.height.clamp(minimum, double.infinity),
    ),
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(width).clamp(minimum, double.infinity);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(width).clamp(minimum, double.infinity);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _target(constraints, child!.getDryLayout(_inner(constraints)));

  @override
  void performLayout() {
    child!.layout(_inner(constraints), parentUsesSize: true);
    size = _target(constraints, child!.size);
    final data = child!.parentData! as BoxParentData;
    data.offset = Alignment.center.alongOffset(size - child!.size as Offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTestChildren(result, position: position)) return true;
    // Forward padding hits to the pill as Material does for padded buttons.
    final center = child!.size.center(Offset.zero);
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: position,
      hitTest: (result, point) => child!.hitTest(result, position: point),
    );
  }
}

class ForgeField extends StatelessWidget {
  const ForgeField({
    super.key,
    required this.label,
    this.error,
    this.scale,
    this.enabled = true,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
    this.keyboardType,
    this.obscureText = false,
    this.autocorrect,
    this.enableSuggestions = true,
    this.autofillHints = const <String>[],
    this.readOnly = false,
    this.onEditingComplete,
    this.textInputAction,
    this.onSubmitted,
  });
  final String label;

  /// Opt in to the recessed field, scaled padding and accent focus outline.
  final ForgeControlScale? scale;
  final bool enabled;
  final String? error;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final TextCapitalization textCapitalization;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool? autocorrect;
  final bool enableSuggestions;
  final Iterable<String>? autofillHints;
  final bool readOnly;
  final VoidCallback? onEditingComplete;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(ForgeRadii.command),
      borderSide: BorderSide.none,
    );
    final theme = ForgeTheme.of(context);
    final scale = this.scale;
    final message = error == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: const TextStyle(color: ForgeColors.ember),
            ),
          );
    final input = TextField(
      enabled: enabled,
      style: scale == null
          ? null
          : TextStyle(fontSize: scale.fontSize, color: ForgeColors.ink),
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      autofocus: autofocus,
      textCapitalization: textCapitalization,
      keyboardType: keyboardType,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      autofillHints: autofillHints,
      readOnly: readOnly,
      onEditingComplete: onEditingComplete,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      decoration: scale == null
          ? InputDecoration(
              labelText: label,
              filled: true,
              fillColor: theme.field,
              border: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  width: ForgeFocus.width,
                  color: ForgeColors.marble,
                ),
              ),
              error: message,
            )
          : InputDecoration(
              labelText: label,
              // The outer surface owns the fill and focus outline in every state.
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              labelStyle: const TextStyle(color: ForgeColors.muted),
              floatingLabelStyle: WidgetStateTextStyle.resolveWith(
                (states) => TextStyle(
                  color: error != null
                      ? ForgeColors.error
                      : states.contains(WidgetState.focused)
                      ? theme.accent
                      : ForgeColors.muted,
                ),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: scale.gap,
                vertical: scale.gap - ForgeSpacing.xs,
              ),
            ),
    );
    if (scale == null) return input;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Relief(error: error != null, child: input),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(top: ForgeSpacing.xs),
            child: message,
          ),
      ],
    );
  }
}

class _Relief extends StatefulWidget {
  const _Relief({required this.error, required this.child});
  final bool error;
  final Widget child;
  @override
  State<_Relief> createState() => _ReliefState();
}

class _ReliefState extends State<_Relief> {
  bool focused = false, hovered = false;
  @override
  Widget build(BuildContext context) {
    final theme = ForgeTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.text,
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: Focus(
        canRequestFocus: false,
        onFocusChange: (value) => setState(() => focused = value),
        child: AnimatedContainer(
          duration: forgeDuration(context, theme.state),
          curve: ForgeMotion.easeForge,
          constraints: const BoxConstraints(
            minHeight: ForgeSpacing.touchTargetMin,
          ),
          decoration: BoxDecoration(
            color: focused
                ? theme.surface1
                : hovered
                ? theme.surface2
                : ForgeColors.brandBlack,
            borderRadius: BorderRadius.circular(ForgeRadii.command),
            border: Border.all(
              width: ForgeFocus.width,
              color: widget.error
                  ? ForgeColors.error
                  : focused
                  ? theme.accent
                  : Colors.transparent,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class ForgeProgress extends StatelessWidget {
  const ForgeProgress({
    super.key,
    required this.value,
    this.label = 'Download',
  });
  final double value;
  final String label;
  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: value,
    semanticsLabel: label,
    semanticsValue: '${(value * 100).round()}%',
    backgroundColor: ForgeTheme.of(context).group,
    color: ForgeColors.marble,
    borderRadius: BorderRadius.circular(ForgeRadii.pill),
  );
}

class ForgeRetry extends StatelessWidget {
  const ForgeRetry({
    super.key,
    required this.message,
    required this.onRetry,
    this.label = 'Retry',
  });
  final String message, label;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: ForgeSpacing.md,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(message, style: const TextStyle(color: ForgeColors.ember)),
      ),
      ForgeButton(label: label, onPressed: onRetry),
    ],
  );
}

enum ForgeModelState {
  available,
  selected,
  disabled,
  loading,
  failed,
  interrupted,
}

class ForgeModelRow extends StatelessWidget {
  const ForgeModelRow({
    super.key,
    required this.title,
    required this.onAction,
    this.state = ForgeModelState.available,
    this.progress = 0,
    this.error = 'Download failed',
    this.leading,
    this.focusNode,
    this.actionLabel,
  });
  final String title, error;
  final String? actionLabel;
  final Widget? leading;
  final FocusNode? focusNode;
  final ForgeModelState state;
  final double progress;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final loading = state == ForgeModelState.loading;
    final failed = state == ForgeModelState.failed;
    final selected = state == ForgeModelState.selected;
    final label =
        actionLabel ??
        switch (state) {
          ForgeModelState.available => 'Download',
          ForgeModelState.loading => 'Pause',
          ForgeModelState.selected => 'Selected',
          ForgeModelState.failed => 'Retry',
          ForgeModelState.interrupted => 'Resume',
          ForgeModelState.disabled => 'Unavailable',
        };
    return Semantics(
      container: true,
      selected: selected,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: ForgeSpacing.listRowMinHeight,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: ForgeSpacing.md,
          vertical: ForgeSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? ForgeTheme.of(context).selection : null,
          borderRadius: BorderRadius.circular(ForgeRadii.bubble),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: ForgeSpacing.sm),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  if (failed)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: const TextStyle(color: ForgeColors.ember),
                      ),
                    ),
                  const SizedBox(height: ForgeSpacing.xs),
                  Visibility(
                    visible: loading || state == ForgeModelState.interrupted,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: ForgeProgress(value: progress),
                  ),
                ],
              ),
            ),
            const SizedBox(width: ForgeSpacing.sm),
            Flexible(
              fit: FlexFit.loose,
              child: ForgeButton(
                label: label,
                focusNode: focusNode,
                onPressed: state == ForgeModelState.disabled ? null : onAction,
                style: loading || selected
                    ? ForgeButtonStyle.secondary
                    : ForgeButtonStyle.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
