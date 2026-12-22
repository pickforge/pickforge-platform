import 'dart:math' show max, min, pi;

import 'package:flutter/material.dart';

import 'controls.dart';
import 'layout.dart';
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
              duration: forgeDuration(context, ForgeTheme.of(context).state),
              curve: ForgeMotion.easeForge,
              height: 3,
              decoration: BoxDecoration(
                borderRadius: _pill,
                color: switch (step) {
                  ForgeStepState.done => ForgeColors.marble,
                  ForgeStepState.current =>
                    ember ? ForgeColors.ember : ForgeColors.ink,
                  ForgeStepState.pending => ForgeTheme.of(context).group,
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

  /// Null disables the selector.
  final ValueChanged<int>? onChanged;

  double _segmentWidth(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double measure(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: ForgeTheme.label),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    var widest = ForgeSpacing.touchTargetMin;
    for (final segment in segments) {
      final count = segment.count;
      final width =
          measure(segment.label) +
          (count == null ? 0 : ForgeSpacing.xs + measure('$count')) +
          2 * ForgeSpacing.sm +
          1;
      widest = max(widest, width);
    }
    return widest;
  }

  Widget _segment(int index) => Expanded(
    child: _MarbleSegmentTile(
      segment: segments[index],
      selected: index == selectedIndex,
      onTap: switch (onChanged) {
        final onChanged? => () => onChanged(index),
        null => null,
      },
    ),
  );

  @override
  Widget build(BuildContext context) => _dimIfDisabled(
    onChanged != null,
    LayoutBuilder(
      builder: (context, constraints) {
        final n = segments.length;
        assert(selectedIndex >= 0 && selectedIndex < n);
        // Size every segment to the widest label so large text scrolls
        // the selector instead of breaking a word across lines.
        final minWidth = _segmentWidth(context) * n;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width:
                constraints.hasBoundedWidth && constraints.maxWidth > minWidth
                ? constraints.maxWidth
                : minWidth,
            child: Material(
              color: ForgeTheme.of(context).surface2,
              borderRadius: _pill,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedAlign(
                      alignment: AlignmentDirectional(
                        n == 1 ? 0 : 2 * selectedIndex / (n - 1) - 1,
                        0,
                      ),
                      duration: forgeDuration(
                        context,
                        ForgeTheme.of(context).state,
                      ),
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
    ),
  );
}

class ForgeUnderlineSegment {
  const ForgeUnderlineSegment(this.label, {required this.detail});
  final String label;

  /// Formatted by the caller, including any count unit or unknown state.
  final String detail;
}

/// A quiet selector for filters with a second line of context.
class ForgeUnderlineTabs extends StatelessWidget {
  const ForgeUnderlineTabs({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<ForgeUnderlineSegment> segments;
  final int selectedIndex;

  /// Null disables every tab.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      assert(selectedIndex >= 0 && selectedIndex < segments.length);
      final text = _TabText(context);
      final layout = _UnderlineLayout.of(segments, constraints, text);
      final stacked = layout.stacked;
      final (start, bottom, lineWidth) = layout.line(selectedIndex);
      final tabs = [
        for (final (i, segment) in segments.indexed)
          _UnderlineTab(
            segment: segment,
            slot: layout.slots[i],
            text: text,
            stacked: stacked,
            selected: i == selectedIndex,
            onTap: onChanged == null ? null : () => onChanged!(i),
          ),
      ];
      final inset = min(
        stacked ? ForgeSpacing.sm : ForgeSpacing.md,
        lineWidth / 8,
      );
      return Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            stacked
                ? Column(mainAxisSize: MainAxisSize.min, children: tabs)
                : Row(mainAxisSize: MainAxisSize.min, children: tabs),
            AnimatedPositionedDirectional(
              key: ValueKey(stacked),
              start: start + inset,
              top: bottom - 2,
              width: lineWidth - 2 * inset,
              height: 2,
              duration: forgeDuration(context, ForgeMotion.state),
              curve: ForgeMotion.easeForge,
              child: IgnorePointer(
                child: _dimIfDisabled(
                  onChanged != null,
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      color: ForgeColors.marble,
                      borderRadius: _pill,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The tab text styles and how they measure in the current context.
class _TabText {
  _TabText(BuildContext context)
    : scaler = MediaQuery.textScalerOf(context),
      direction = Directionality.of(context),
      label = ForgeTheme.label.copyWith(
        inherit: false,
        fontWeight: MediaQuery.boldTextOf(context)
            ? FontWeight.bold
            : FontWeight.w600,
        height: 1.24,
      ),
      detail = ForgeTheme.label.copyWith(
        inherit: false,
        fontWeight: MediaQuery.boldTextOf(context)
            ? FontWeight.bold
            : FontWeight.w500,
        fontSize: 11.5,
        height: 1.24,
        color: ForgeColors.muted,
      );

  final TextScaler scaler;
  final TextDirection direction;
  final TextStyle label;
  final TextStyle detail;

  Size measure(String text, TextStyle style, [double width = double.infinity]) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final size = painter.size;
    painter.dispose();
    return size;
  }
}

typedef _TabSlot = ({double width, double height, double inset, bool inline});

/// Where each tab and the underline go: side by side when every tab fits,
/// otherwise stacked as a list.
class _UnderlineLayout {
  const _UnderlineLayout(this.stacked, this.slots);

  factory _UnderlineLayout.of(
    List<ForgeUnderlineSegment> segments,
    BoxConstraints constraints,
    _TabText text,
  ) {
    // Reserve each tab's own intrinsic width before sharing spare space.
    final sizes = [
      for (final s in segments)
        (
          text.measure(s.label, text.label),
          text.measure(s.detail, text.detail),
        ),
    ];
    final widths = [
      for (final (a, b) in sizes)
        max(
          ForgeSpacing.touchTargetMin,
          max(a.width, b.width).ceilToDouble() + ForgeSpacing.xs,
        ),
    ];
    final total = widths.reduce((a, b) => a + b);
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : total;
    if (total <= width) return _row(sizes, widths, width - total);
    final available = max(0.0, width - 2 * ForgeSpacing.sm);
    return _UnderlineLayout(true, [
      for (final (i, s) in segments.indexed)
        _stackedSlot(s, sizes[i], width, available, text),
    ]);
  }

  final bool stacked;
  final List<_TabSlot> slots;

  static _UnderlineLayout _row(
    List<(Size, Size)> sizes,
    List<double> widths,
    double spare,
  ) {
    final extra = spare / widths.length;
    // Side by side, every tab takes the tallest tab's height so the
    // underline sits on one baseline.
    final height = _height(
      sizes.map((s) => s.$1.height + s.$2.height).reduce(max) + ForgeSpacing.xs,
    );
    return _UnderlineLayout(false, [
      for (final w in widths)
        (
          width: w + extra,
          height: height,
          inset: ForgeSpacing.xs / 2,
          inline: false,
        ),
    ]);
  }

  static _TabSlot _stackedSlot(
    ForgeUnderlineSegment segment,
    (Size, Size) size,
    double width,
    double available,
    _TabText text,
  ) {
    final (label, detail) = size;
    final inline = label.width + detail.width + ForgeSpacing.xs <= available;
    // A stacked row sizes to its own content. A narrow one puts the detail
    // on its own line.
    final content = inline
        ? max(label.height, detail.height)
        : text.measure(segment.label, text.label, available).height +
              text.measure(segment.detail, text.detail, available).height +
              ForgeSpacing.xs;
    return (
      width: width,
      height: _height(content),
      inset: ForgeSpacing.sm,
      inline: inline,
    );
  }

  static double _height(double content) => max(
    ForgeSpacing.touchTargetMin,
    content.ceilToDouble() + ForgeSpacing.md,
  );

  /// The selected tab's start, bottom edge and width.
  (double, double, double) line(int index) {
    var offset = 0.0;
    for (final slot in slots.take(index)) {
      offset += stacked ? slot.height : slot.width;
    }
    final slot = slots[index];
    return stacked
        ? (0, offset + slot.height, slot.width)
        : (offset, slot.height, slot.width);
  }
}

class _UnderlineTab extends StatelessWidget {
  const _UnderlineTab({
    required this.segment,
    required this.slot,
    required this.text,
    required this.stacked,
    required this.selected,
    required this.onTap,
  });

  final ForgeUnderlineSegment segment;
  final _TabSlot slot;
  final _TabText text;
  final bool stacked;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      segment.label,
      style: text.label.copyWith(
        color: selected ? ForgeColors.ink : ForgeColors.muted,
      ),
      textAlign: stacked ? TextAlign.start : TextAlign.center,
    );
    final value = Text(
      segment.detail,
      style: text.detail,
      textAlign: stacked ? TextAlign.end : TextAlign.center,
    );
    final content = slot.inline
        ? Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [title, value],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: ForgeSpacing.xs,
            children: stacked
                ? [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: title,
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: value,
                    ),
                  ]
                : [title, value],
          );
    return SizedBox(
      width: slot.width,
      height: slot.height,
      child: Semantics(
        button: true,
        selected: selected,
        enabled: onTap != null,
        label: '${segment.label}, ${segment.detail}',
        child: _RingInkWell(
          radius: BorderRadius.circular(ForgeRadii.focus),
          onTap: onTap,
          child: ExcludeSemantics(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: slot.inset),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

class _MarbleSegmentTile extends StatefulWidget {
  const _MarbleSegmentTile({
    required this.segment,
    required this.selected,
    required this.onTap,
  });
  final ForgeMarbleSegment segment;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<_MarbleSegmentTile> createState() => _MarbleSegmentTileState();
}

class _MarbleSegmentTileState extends State<_MarbleSegmentTile> {
  bool focused = false;

  // At large text the selector scrolls; bring the chosen or focused segment
  // into view with the least movement.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    context.findRenderObject()?.showOnScreen(
      duration: forgeDuration(context, ForgeTheme.of(context).state),
      curve: ForgeMotion.easeForge,
    );
  });

  @override
  void didUpdateWidget(_MarbleSegmentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) _reveal();
  }

  @override
  Widget build(BuildContext context) {
    final segment = widget.segment;
    final selected = widget.selected;
    final style = ForgeTheme.label.copyWith(
      color: selected ? ForgeColors.onMarble : ForgeColors.muted,
    );
    return Semantics(
      selected: selected,
      button: true,
      enabled: widget.onTap != null,
      label: segment.label,
      value: segment.count?.toString(),
      child: InkWell(
        focusColor: Colors.transparent,
        borderRadius: _pill,
        onTap: widget.onTap,
        onFocusChange: (value) {
          setState(() => focused = value);
          if (value) _reveal();
        },
        child: ExcludeSemantics(
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: _pill,
              border: focused
                  ? Border.all(
                      width: ForgeFocus.width,
                      color: selected
                          ? ForgeColors.onMarble
                          : ForgeColors.marble,
                    )
                  : null,
            ),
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
                            ? style.copyWith(
                                color: ForgeTheme.of(context).group,
                              )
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

  /// Null disables the toggle.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = forgeDuration(context, ForgeMotion.press);
    final onChanged = this.onChanged;
    return Semantics(
      label: label,
      toggled: value,
      enabled: onChanged != null,
      child: _RingInkWell(
        onTap: onChanged == null ? null : () => onChanged(!value),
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
                color: value
                    ? ForgeColors.marble
                    : ForgeTheme.of(context).group,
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
                  color: value
                      ? ForgeTheme.of(context).ground
                      : ForgeColors.muted,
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
  void didUpdateWidget(ForgeRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null) pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    // At large text the value moves under the title so no word breaks.
    final stackValue = MediaQuery.textScalerOf(context).scale(15) >= 15 * 1.6;
    final value = widget.value;
    final group = ForgeRowInset.maybeOf(context);
    final inset = widget.onTap == null ? 0.0 : group?.inset ?? ForgeSpacing.sm;
    final radius =
        group?.radius ??
        const BorderRadius.all(Radius.circular(ForgeRadii.focus));
    final row = AnimatedContainer(
      duration: forgeDuration(context, ForgeMotion.press),
      curve: ForgeMotion.easeForge,
      constraints: const BoxConstraints(minHeight: 52),
      decoration: BoxDecoration(
        color: pressed ? ForgeTheme.of(context).selection : Colors.transparent,
        borderRadius: radius,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: inset,
        vertical: ForgeSpacing.xs,
      ),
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
                if (stackValue && value != null)
                  Text(value, style: ForgeTheme.value),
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
          if (!stackValue && value != null)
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
      child: ForgeBleed(
        amount: inset,
        child: _RingInkWell(
          onTap: widget.onTap,
          radius: radius,
          onHighlightChanged: (down) => setState(() => pressed = down),
          child: row,
        ),
      ),
    );
  }
}

/// Fits row highlights to a card that pads its rows by [inset]. Without it a
/// tappable [ForgeRow] paints its highlight 8 dp past its content.
class ForgeRowInset extends InheritedWidget {
  const ForgeRowInset({
    super.key,
    required this.inset,
    this.radius = BorderRadius.zero,
    required super.child,
  });
  final double inset;
  final BorderRadius radius;

  static ForgeRowInset? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ForgeRowInset>();

  @override
  bool updateShouldNotify(ForgeRowInset old) =>
      inset != old.inset || radius != old.radius;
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
    duration: forgeDuration(context, ForgeTheme.of(context).panel),
    curve: ForgeMotion.easeForge,
    tween: Tween(end: expanded ? 1.0 : 0.0),
    builder: (context, t, child) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
            // Rows in an open body paint their highlight past its sides.
            clipBehavior: t < 1 ? Clip.hardEdge : Clip.none,
            child: Align(
              alignment: AlignmentDirectional.topStart,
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
  }) : deadline = null,
       remaining = null,
       details = null;

  /// Full Panteão layout. Supply localized text and the fraction of time left.
  const ForgeDecisionStage.stage({
    super.key,
    required this.bust,
    required this.title,
    required this.question,
    required this.counter,
    required String deadline,
    required double remaining,
    this.details,
    required this.primaryLabel,
    required this.onPrimary,
    required this.quietLabel,
    required this.onQuiet,
  }) : assert(remaining >= 0 && remaining <= 1),
       deadline = deadline,
       remaining = remaining;

  final String? deadline;
  final double? remaining;
  final Widget? details;
  final Widget bust;
  final String title, question, counter, primaryLabel, quietLabel;
  final VoidCallback? onPrimary, onQuiet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final reduced = forgeReducedMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
      duration: forgeDuration(context, ForgeTheme.of(context).state),
      curve: ForgeMotion.easeForge,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, ForgeSpacing.sm * (1 - t)),
          child: child,
        ),
      ),
      child: deadline != null ? _stage(context, theme) : _card(context, theme),
    );
  }

  Widget _stage(BuildContext context, TextTheme theme) => Material(
    color: ForgeTheme.of(context).ground,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: remaining,
            child: const ColoredBox(
              color: ForgeColors.ember,
              child: SizedBox(height: 2),
            ),
          ),
        ),
        Flexible(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.hasBoundedHeight
                      ? constraints.maxHeight
                      : 0,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Padding(
                      padding: const EdgeInsets.all(ForgeSpacing.inset),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: ForgeSpacing.sm,
                        children: [
                          Center(
                            child: SizedBox.square(
                              dimension: ForgeBrasaEditorial.stageBust,
                              child: bust,
                            ),
                          ),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: ForgeSpacing.xs,
                            spacing: ForgeSpacing.sm,
                            children: [
                              Text(
                                deadline!,
                                style: ForgeTheme.label.copyWith(
                                  color: ForgeColors.ember,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                counter,
                                style: ForgeTheme.label.copyWith(
                                  color: ForgeColors.muted,
                                ),
                              ),
                            ],
                          ),
                          Semantics(
                            header: true,
                            child: Text(title, style: theme.headlineLarge),
                          ),
                          Text(question, style: theme.bodyMedium),
                          if (details case final body?) body,
                          ForgeButton(
                            size: ForgeButtonSize.stage,
                            label: primaryLabel,
                            onPressed: onPrimary,
                          ),
                          ForgeButton(
                            size: ForgeButtonSize.stage,
                            style: ForgeButtonStyle.secondary,
                            label: quietLabel,
                            onPressed: onQuiet,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _cardHeader(TextTheme theme) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: ForgeSpacing.sm,
    children: [
      Expanded(
        flex: 2,
        child: Semantics(
          header: true,
          child: Text(title, style: theme.titleLarge!.copyWith(fontSize: 22)),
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
                style: ForgeTheme.label.copyWith(color: ForgeColors.ink),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _card(BuildContext context, TextTheme theme) => LayoutBuilder(
    builder: (context, constraints) {
      final stack =
          constraints.maxWidth < 340 ||
          MediaQuery.textScalerOf(context).scale(15) >= 15 * 1.6;
      final portrait = SizedBox(width: 90, height: 108, child: bust);
      final actions = [
        ForgeButton(label: primaryLabel, onPressed: onPrimary),
        TextButton(
          onPressed: onQuiet,
          style:
              TextButton.styleFrom(
                foregroundColor: ForgeColors.body,
                minimumSize: const Size.square(ForgeSpacing.touchTargetMin),
                animationDuration: forgeDuration(context, ForgeMotion.press),
                shape: const StadiumBorder(),
              ).copyWith(
                side: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? const BorderSide(
                          width: ForgeFocus.width,
                          color: ForgeColors.marble,
                        )
                      : BorderSide.none,
                ),
              ),
          child: Text(quietLabel, textAlign: TextAlign.center),
        ),
      ];
      final content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ForgeSpacing.sm,
        children: [
          _cardHeader(theme),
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
        color: ForgeTheme.of(context).surface1,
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
  );
}

/// Dims a control that has no handler, as disabled controls do elsewhere.
Widget _dimIfDisabled(bool enabled, Widget child) =>
    enabled ? child : Opacity(opacity: 0.5, child: child);

/// InkWell with the shared 2 dp marble focus ring drawn above its child.
class _RingInkWell extends StatefulWidget {
  const _RingInkWell({
    required this.onTap,
    required this.child,
    this.radius = _pill,
    this.onHighlightChanged,
  });
  final VoidCallback? onTap;
  final Widget child;
  final BorderRadius radius;
  final ValueChanged<bool>? onHighlightChanged;

  @override
  State<_RingInkWell> createState() => _RingInkWellState();
}

class _RingInkWellState extends State<_RingInkWell> {
  bool focused = false;

  @override
  Widget build(BuildContext context) => _dimIfDisabled(
    widget.onTap != null,
    InkWell(
      focusColor: Colors.transparent,
      highlightColor: Colors.transparent,
      borderRadius: widget.radius,
      onTap: widget.onTap,
      onHighlightChanged: widget.onHighlightChanged,
      onFocusChange: (value) => setState(() => focused = value),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.radius,
          border: focused
              ? Border.all(width: ForgeFocus.width, color: ForgeColors.marble)
              : null,
        ),
        child: widget.child,
      ),
    ),
  );
}
