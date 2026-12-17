import 'dart:math' show pi;

import 'package:flutter/material.dart';

import 'controls.dart';
import 'theme.dart';
import 'tokens.g.dart';

const _pill = BorderRadius.all(Radius.circular(ForgeRadii.pill));

enum ForgeStepState { done, current, pending, blocked }

class ForgeStepTrack extends StatelessWidget {
  const ForgeStepTrack({
    super.key,
    required this.steps,
    required this.semanticLabel,
    this.ember = false,
  });
  final List<ForgeStepState> steps;
  final String semanticLabel;
  final bool ember;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: Row(
      spacing: 2,
      children: [
        for (final step in steps)
          Expanded(
            child: AnimatedContainer(
              duration: forgeDuration(context, ForgeMotion.state),
              curve: ForgeMotion.easeForge,
              height: 3,
              decoration: BoxDecoration(
                borderRadius: _pill,
                color: switch (step) {
                  ForgeStepState.done => ForgeColors.marble,
                  ForgeStepState.current =>
                    ember ? ForgeColors.ember : ForgeColors.ink,
                  ForgeStepState.pending => ForgeColors.group,
                  ForgeStepState.blocked => ForgeColors.error,
                },
              ),
            ),
          ),
      ],
    ),
  );
}

class ForgeMarbleSegment {
  const ForgeMarbleSegment(this.label, {this.count});
  final String label;
  final int? count;
}

class ForgeMarbleSelector extends StatelessWidget {
  const ForgeMarbleSelector({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
  });
  final List<ForgeMarbleSegment> segments;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  Widget _segment(int index) {
    final segment = segments[index];
    final selected = index == selectedIndex;
    final style = ForgeTheme.label.copyWith(
      color: selected ? ForgeColors.onMarble : ForgeColors.muted,
    );
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: segment.label,
        value: segment.count?.toString(),
        child: InkWell(
          focusColor: ForgeColors.selection,
          borderRadius: _pill,
          onTap: () => onChanged(index),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ForgeSpacing.sm,
                vertical: ForgeSpacing.xs,
              ),
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: ForgeSpacing.xs,
                  children: [
                    Text(
                      segment.label,
                      style: style,
                      textAlign: TextAlign.center,
                    ),
                    if (segment.count case final count?)
                      Text(
                        '$count',
                        style: count == 0 && selected
                            ? style.copyWith(color: ForgeColors.group)
                            : style,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final n = segments.length;
      assert(selectedIndex >= 0 && selectedIndex < n);
      final minWidth = ForgeSpacing.touchTargetMin * n;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: constraints.hasBoundedWidth && constraints.maxWidth > minWidth
              ? constraints.maxWidth
              : minWidth,
          child: Material(
            color: ForgeColors.surface2,
            borderRadius: _pill,
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedAlign(
                    alignment: AlignmentDirectional(
                      n == 1 ? 0 : 2 * selectedIndex / (n - 1) - 1,
                      0,
                    ),
                    duration: forgeDuration(context, ForgeMotion.state),
                    curve: ForgeMotion.easeForge,
                    child: FractionallySizedBox(
                      widthFactor: 1 / n,
                      heightFactor: 1,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: ForgeColors.marble,
                          borderRadius: _pill,
                        ),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: ForgeSpacing.touchTargetMin,
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [for (var i = 0; i < n; i++) _segment(i)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class ForgeMarbleToggle extends StatelessWidget {
  const ForgeMarbleToggle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = forgeDuration(context, ForgeMotion.press);
    return Semantics(
      label: label,
      toggled: value,
      child: InkWell(
        focusColor: ForgeColors.selection,
        borderRadius: _pill,
        onTap: () => onChanged(!value),
        child: SizedBox.square(
          dimension: ForgeSpacing.touchTargetMin,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: ForgeMotion.easeForge,
              width: 44,
              height: 26,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: _pill,
                color: value ? ForgeColors.marble : ForgeColors.group,
              ),
              alignment: value
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: AnimatedContainer(
                duration: duration,
                curve: ForgeMotion.easeForge,
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? ForgeColors.ground : ForgeColors.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ForgeRow extends StatefulWidget {
  const ForgeRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.value,
    this.trailing,
    this.onTap,
  });
  final String title;
  final String? subtitle, value;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  @override
  State<ForgeRow> createState() => _ForgeRowState();
}

class _ForgeRowState extends State<ForgeRow> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final row = AnimatedContainer(
      duration: forgeDuration(context, ForgeMotion.press),
      curve: ForgeMotion.easeForge,
      constraints: const BoxConstraints(minHeight: 52),
      color: pressed ? ForgeColors.selection : Colors.transparent,
      padding: const EdgeInsets.symmetric(vertical: ForgeSpacing.xs),
      child: Row(
        spacing: ForgeSpacing.sm,
        children: [
          if (widget.leading case final leading?) leading,
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: theme.titleMedium!.copyWith(color: ForgeColors.ink),
                ),
                if (widget.subtitle case final subtitle?)
                  Text(
                    subtitle,
                    style: ForgeTheme.label.copyWith(
                      fontWeight: FontWeight.w400,
                      color: ForgeColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (widget.value case final value?)
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: ForgeTheme.value,
                ),
              ),
            ),
          if (widget.trailing case final trailing?)
            trailing
          else if (widget.onTap != null)
            const _Chevron(),
        ],
      ),
    );
    if (widget.onTap == null) return row;
    return Semantics(
      button: true,
      child: InkWell(
        focusColor: ForgeColors.selection,
        onTap: widget.onTap,
        highlightColor: Colors.transparent,
        onHighlightChanged: (down) => setState(() => pressed = down),
        child: row,
      ),
    );
  }
}

// Draw the 1.7 dp stroke without requiring a Material icon font in the host.
class _Chevron extends StatelessWidget {
  const _Chevron();
  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: ForgeColors.muted, width: 1.7);
    return SizedBox.square(
      dimension: 20,
      child: Center(
        child: Transform.rotate(
          angle: Directionality.of(context) == TextDirection.rtl
              ? 3 * pi / 4
              : -pi / 4,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              border: Border(right: side, bottom: side),
            ),
          ),
        ),
      ),
    );
  }
}

class ForgeExpandableRow extends StatelessWidget {
  const ForgeExpandableRow({
    super.key,
    required this.title,
    required this.expanded,
    required this.onChanged,
    required this.body,
    this.subtitle,
    this.leading,
    this.value,
  });
  final String title;
  final String? subtitle, value;
  final Widget? leading;
  final Widget body;
  final bool expanded;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    duration: forgeDuration(context, ForgeMotion.panel),
    curve: ForgeMotion.easeForge,
    tween: Tween(end: expanded ? 1.0 : 0.0),
    builder: (context, t, child) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          expanded: expanded,
          child: ForgeRow(
            title: title,
            subtitle: subtitle,
            leading: leading,
            value: value,
            onTap: () => onChanged(!expanded),
            trailing: Transform.rotate(
              angle:
                  t *
                  (Directionality.of(context) == TextDirection.rtl ? -pi : pi) /
                  2,
              child: const _Chevron(),
            ),
          ),
        ),
        if (t > 0)
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: t,
              child: Opacity(opacity: t, child: child),
            ),
          ),
      ],
    ),
    child: body,
  );
}

/// Insert while a decision is pending. The caller owns the bust and actions.
class ForgeDecisionStage extends StatelessWidget {
  const ForgeDecisionStage({
    super.key,
    required this.bust,
    required this.title,
    required this.question,
    required this.counter,
    required this.primaryLabel,
    required this.onPrimary,
    required this.quietLabel,
    required this.onQuiet,
  });
  final Widget bust;
  final String title, question, counter, primaryLabel, quietLabel;
  final VoidCallback onPrimary, onQuiet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final reduced = forgeReducedMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
      duration: forgeDuration(context, ForgeMotion.state),
      curve: ForgeMotion.easeForge,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, ForgeSpacing.sm * (1 - t)),
          child: child,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack =
              constraints.maxWidth < 340 ||
              MediaQuery.textScalerOf(context).scale(15) >= 15 * 1.6;
          final portrait = SizedBox(width: 90, height: 108, child: bust);
          final actions = [
            ForgeButton(label: primaryLabel, onPressed: onPrimary),
            TextButton(
              onPressed: onQuiet,
              style: TextButton.styleFrom(
                foregroundColor: ForgeColors.body,
                minimumSize: const Size.square(ForgeSpacing.touchTargetMin),
                animationDuration: forgeDuration(context, ForgeMotion.press),
              ),
              child: Text(quietLabel, textAlign: TextAlign.center),
            ),
          ];
          final content = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ForgeSpacing.sm,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ForgeSpacing.sm,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      title,
                      style: theme.titleLarge!.copyWith(fontSize: 22),
                    ),
                  ),
                  Flexible(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: ForgeSpacing.xs,
                      children: [
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ForgeColors.ember,
                          ),
                          child: SizedBox.square(dimension: 6),
                        ),
                        Flexible(
                          child: Text(
                            counter,
                            style: ForgeTheme.label.copyWith(
                              color: ForgeColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Text(question, style: theme.bodyMedium),
              if (stack)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: actions,
                )
              else
                Wrap(
                  spacing: ForgeSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
            ],
          );
          return Material(
            color: ForgeColors.surface1,
            borderRadius: BorderRadius.circular(ForgeRadii.card),
            child: Padding(
              padding: const EdgeInsets.all(ForgeSpacing.inset),
              child: stack
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: ForgeSpacing.md,
                      children: [portrait, content],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: ForgeSpacing.md,
                      children: [
                        portrait,
                        Expanded(child: content),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}
