import 'package:flutter/material.dart';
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
    this.focusNode,
    this.autofocus = false,
  }) : assert(style != ForgeButtonStyle.circle || icon != null);
  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final ForgeButtonStyle style;
  final ForgeButtonSize size;
  final bool loading, autofocus;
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

  ButtonStyle _buttonStyle(BuildContext context, bool circle) {
    final compact = !circle && widget.size != ForgeButtonSize.standard;
    final height = circle ? ForgeSpacing.touchTargetMin : _height;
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
      minimumSize: Size(compact ? ForgeSpacing.touchTargetMin : height, height),
      visualDensity: compact ? VisualDensity.standard : null,
      tapTargetSize: compact ? MaterialTapTargetSize.padded : null,
      textStyle: compact
          ? ForgeTheme.label.copyWith(fontSize: 14, fontWeight: FontWeight.w600)
          : null,
      padding: circle
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(
              horizontal: ForgeSpacing.lg,
              vertical: compact ? ForgeSpacing.xs : ForgeSpacing.sm,
            ),
      shape: circle ? const CircleBorder() : const StadiumBorder(),
      animationDuration: forgeDuration(context, theme.state),
      overlayColor: Colors.transparent,
      // The button draws its own focus ring; ignore an app theme's side.
      side: BorderSide.none,
    );
  }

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
    return Semantics(
      liveRegion: widget.loading,
      value: widget.loading ? 'Loading' : null,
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
                scale: down ? 0.94 : 1,
                duration: reduced ? Duration.zero : ForgeMotion.press,
                curve: ForgeMotion.easeForge,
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
              if (widget.loading)
                Positioned(
                  bottom: 4,
                  left: 14,
                  right: 14,
                  child: LinearProgressIndicator(
                    value: reduced ? 0.5 : null,
                    color: ForgeColors.marble,
                    minHeight: 2,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ForgeField extends StatelessWidget {
  const ForgeField({
    super.key,
    required this.label,
    this.error,
    this.controller,
    this.focusNode,
    this.onChanged,
  });
  final String label;
  final String? error;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(ForgeRadii.command),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: ForgeTheme.of(context).field,
        border: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(
            width: ForgeFocus.width,
            color: ForgeColors.marble,
          ),
        ),
        error: error == null
            ? null
            : Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  style: const TextStyle(color: ForgeColors.ember),
                ),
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
