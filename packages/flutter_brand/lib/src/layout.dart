import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'controls.dart';
import 'theme.dart';
import 'tokens.g.dart';

abstract final class ForgePanel {
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
  }) {
    final panelColor = ForgeTheme.of(context).surfaceNeutral;
    final navigator = Navigator.of(context);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    final reduced = forgeReducedMotion(context);
    final route = RawDialogRoute<T>(
      requestFocus: true,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: ForgeColors.scrim,
      transitionDuration: forgeDuration(context, ForgeTheme.of(context).panel),
      pageBuilder: (context, _, _) => themes.wrap(
        MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: SafeArea(
            child: Dialog(
              backgroundColor: panelColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(ForgeRadii.card),
              ),
              insetPadding: const EdgeInsets.all(ForgeSpacing.inset),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(ForgeSpacing.xl),
                child: Builder(builder: builder),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (context, animation, _, child) {
        if (reduced) return child;
        final t = ForgeMotion.easeForge.transform(animation.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, ForgeSpacing.lg * (1 - t)),
            child: child,
          ),
        );
      },
    );
    return navigator.push(route);
  }

  /// The same panel, from the bottom edge. Drag, the back button or a tap
  /// outside closes it. The content scrolls and stays above the keyboard.
  /// Set [ownScroll] when [builder] returns a list or another scroll view that
  /// brings its own padding.
  static Future<T?> sheet<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool ownScroll = false,
  }) {
    final theme = ForgeTheme.of(context);
    final reduced = forgeReducedMotion(context);
    return showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: theme.surfaceNeutral,
      barrierColor: ForgeColors.scrim,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ForgeRadii.card),
        ),
      ),
      sheetAnimationStyle: reduced
          ? AnimationStyle.noAnimation
          : AnimationStyle(
              duration: theme.panel,
              reverseDuration: ForgeMotion.exit,
              curve: ForgeMotion.easeForge,
              // The controller runs backwards on the way out.
              reverseCurve: ForgeMotion.easeExit.flipped,
            ),
      builder: (context) {
        final media = MediaQuery.of(context);
        // The sheet clears the keyboard and the system bar once, so its content
        // must not see the keyboard again.
        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: MediaQuery(
            data: media
                .copyWith(disableAnimations: reduced)
                .removeViewInsets(removeBottom: true),
            child: SafeArea(
              top: false,
              child: Builder(
                builder: (context) => ownScroll
                    ? builder(context)
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          ForgeSpacing.inset,
                          0,
                          ForgeSpacing.inset,
                          ForgeSpacing.xl,
                        ),
                        child: builder(context),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Keep selection in the consumer. Both subtrees stay mounted on resize.
class ForgeTwoPane extends StatefulWidget {
  const ForgeTwoPane({
    super.key,
    required this.list,
    required this.detail,
    this.breakpoint = 640,
    this.showDetail = true,
  });
  final Widget list, detail;
  final double breakpoint;
  final bool showDetail;
  @override
  State<ForgeTwoPane> createState() => _TwoPaneState();
}

class _TwoPaneState extends State<ForgeTwoPane> {
  bool collapsed = false;
  late bool detail = widget.showDetail;
  final listScope = FocusScopeNode();
  final detailScope = FocusScopeNode();
  @override
  void dispose() {
    listScope.dispose();
    detailScope.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ForgeTwoPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showDetail != widget.showDetail) detail = widget.showDetail;
  }

  Widget pane(Widget child, FocusScopeNode node, bool visible, double width) =>
      Offstage(
        offstage: !visible,
        child: SizedBox(
          width: width,
          child: TickerMode(
            enabled: visible,
            child: FocusScope(
              node: node,
              onFocusChange: (focused) {
                if (focused) detail = node == detailScope;
              },
              canRequestFocus: visible,
              child: child,
            ),
          ),
        ),
      );
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= widget.breakpoint;
      final split = wide && !collapsed;
      final showList = split || !wide && !detail;
      final listWidth = split ? box.maxWidth * .42 : box.maxWidth;
      final action = wide
          ? (split ? 'Hide list' : 'Show list')
          : (detail ? 'Show list' : 'Show detail');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ForgeButton(
            style: ForgeButtonStyle.secondary,
            label: action,
            onPressed: () => setState(() {
              if (wide) {
                collapsed = !collapsed;
              } else {
                detail = !detail;
              }
            }),
          ),
          Expanded(
            child: Row(
              children: [
                pane(widget.list, listScope, showList, listWidth),
                if (split)
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: ForgeColors.hairline,
                  ),
                KeyedSubtree(
                  key: const ValueKey('detail'),
                  child: pane(
                    widget.detail,
                    detailScope,
                    split || !showList,
                    split ? box.maxWidth - listWidth - 1 : box.maxWidth,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Lays out [child] wider than its slot by [amount] on each side, so a tappable
/// with that much horizontal padding keeps its content aligned with the page
/// while its highlight clears the content. The slot still bounds taps.
class ForgeBleed extends SingleChildRenderObjectWidget {
  const ForgeBleed({super.key, this.amount = ForgeSpacing.sm, super.child});
  final double amount;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBleed(amount);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderBleed).amount = amount;
}

class _RenderBleed extends RenderShiftedBox {
  _RenderBleed(this._amount) : super(null);

  double _amount;
  set amount(double value) {
    if (value == _amount) return;
    _amount = value;
    markNeedsLayout();
  }

  BoxConstraints _widen(BoxConstraints constraints) => constraints.copyWith(
    minWidth: constraints.minWidth + 2 * _amount,
    maxWidth: constraints.maxWidth + 2 * _amount,
  );

  Size _narrow(BoxConstraints constraints, Size child) =>
      constraints.constrain(Size(child.width - 2 * _amount, child.height));

  @override
  double computeMinIntrinsicWidth(double height) =>
      max(0, super.computeMinIntrinsicWidth(height) - 2 * _amount);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      max(0, super.computeMaxIntrinsicWidth(height) - 2 * _amount);

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(width + 2 * _amount);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(width + 2 * _amount);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return _narrow(constraints, child.getDryLayout(_widen(constraints)));
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child?.getDryBaseline(_widen(constraints), baseline);

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_widen(constraints), parentUsesSize: true);
    size = _narrow(constraints, child.size);
    (child.parentData! as BoxParentData).offset = Offset(-_amount, 0);
  }
}
