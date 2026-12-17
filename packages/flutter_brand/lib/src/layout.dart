import 'package:flutter/material.dart';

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
