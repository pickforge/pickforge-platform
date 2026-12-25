import 'package:flutter/material.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

import 'artwork.dart';
import 'samples.dart';

enum GalleryItem {
  button('Controls', 'Buttons', 'ForgeButton'),
  field('Controls', 'Text field', 'ForgeField'),
  toggle('Controls', 'Toggle', 'ForgeMarbleToggle'),
  selector('Navigation', 'Segmented selector', 'ForgeMarbleSelector'),
  tabs('Navigation', 'Underline tabs', 'ForgeUnderlineTabs'),
  panes('Navigation', 'Two panes', 'ForgeTwoPane'),
  row('Lists', 'Row', 'ForgeRow'),
  expandable('Lists', 'Expandable row', 'ForgeExpandableRow'),
  model('Lists', 'Model row', 'ForgeModelRow'),
  progress('Feedback', 'Progress', 'ForgeProgress'),
  steps('Feedback', 'Step track', 'ForgeStepTrack'),
  retry('Feedback', 'Retry', 'ForgeRetry'),
  ring('Feedback', 'Ring', 'ForgeProgressRing'),
  notice('Feedback', 'Notice', 'ForgeNotice'),
  panel('Decisions', 'Panel', 'ForgePanel'),
  sheet('Decisions', 'Sheet', 'ForgePanel.sheet'),
  decision('Decisions', 'Decision stage', 'ForgeDecisionStage'),
  portrait('Artwork', 'Portrait', 'ForgePortrait'),
  statue('Artwork', 'Living statue', 'ForgeLivingStatue'),
  lasca('Artwork', 'Lasca', 'ForgeLasca');

  const GalleryItem(this.group, this.label, this.widgetName);
  final String group, label, widgetName;

  Widget sample() => switch (this) {
    button => const Buttons(),
    field => const FieldSample(),
    toggle => const ToggleSample(),
    selector => const SelectionSample(),
    tabs => const SelectionSample(tabs: true),
    panes => const Panes(),
    row => const RowSample(),
    expandable => const RowSample(expandable: true),
    model => const ModelSample(),
    progress => const ProgressSample(),
    steps => const ProgressSample(steps: true),
    retry => const RetrySample(),
    ring => const RingSample(),
    notice => const NoticeSample(),
    panel => const PanelSample(),
    sheet => const PanelSample(sheet: true),
    decision => const DecisionSample(),
    portrait => const Artwork(ArtworkKind.portrait),
    statue => const Artwork(ArtworkKind.statue),
    lasca => const Artwork(ArtworkKind.lasca),
  };
}

class Catalogue extends StatelessWidget {
  const Catalogue({
    super.key,
    required this.item,
    required this.replay,
    required this.select,
  });
  final GalleryItem item;
  final int replay;
  final ValueChanged<GalleryItem> select;

  Widget menu(ValueChanged<GalleryItem> choose, {Key? selectedKey}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final entry in GalleryItem.values) ...[
        if (entry.index == 0 ||
            GalleryItem.values[entry.index - 1].group != entry.group)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              ForgeSpacing.md,
              ForgeSpacing.lg,
              0,
              ForgeSpacing.xs,
            ),
            child: Text(
              entry.group.toUpperCase(),
              style: ForgeTheme.sectionLabel.copyWith(color: ForgeColors.muted),
            ),
          ),
        ListTile(
          key: item == entry ? selectedKey : null,
          selected: item == entry,
          selectedColor: ForgeColors.ink,
          selectedTileColor: ForgeColors.selection,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ForgeRadii.command),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: ForgeSpacing.md,
          ),
          minTileHeight: ForgeSpacing.touchTargetMin,
          title: Text(entry.label),
          onTap: () => choose(entry),
        ),
      ],
    ],
  );

  Future<void> pick(BuildContext context) async {
    final next = await ForgePanel.show<GalleryItem>(
      context,
      builder: (context) => SizedBox(
        width: 320,
        child: menu((entry) => Navigator.pop(context, entry)),
      ),
    );
    if (context.mounted && next != null) select(next);
  }

  Widget preview(BuildContext context) => SingleChildScrollView(
    key: ValueKey((item, replay)),
    padding: const EdgeInsets.symmetric(vertical: ForgeSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: ForgeSpacing.sm,
          runSpacing: ForgeSpacing.xs,
          children: [
            Text(
              item.widgetName,
              style: ForgeTheme.code.copyWith(color: ForgeColors.muted),
            ),
            Wrap(
              spacing: ForgeSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '100 px',
                  style: ForgeTheme.code.copyWith(
                    fontSize: 12,
                    color: ForgeColors.muted,
                  ),
                ),
                const CustomPaint(
                  key: ValueKey('scale-ruler'),
                  size: Size(100, 10),
                  painter: _Ruler(),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: ForgeSpacing.sm),
        Text(item.label, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: ForgeSpacing.xl),
        item.sample(),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final narrow =
          box.maxWidth < 720 ||
          MediaQuery.textScalerOf(context).scale(15) >= 24;
      return Flex(
        direction: narrow ? Axis.vertical : Axis.horizontal,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (narrow)
            ForgeButton(
              label: 'All components',
              style: ForgeButtonStyle.secondary,
              onPressed: () => pick(context),
            )
          else ...[
            SizedBox(
              width: 232,
              child: _Sidebar(
                buildMenu: (key) => menu(select, selectedKey: key),
              ),
            ),
            const VerticalDivider(
              width: ForgeSpacing.xxxl,
              color: ForgeColors.hairline,
            ),
          ],
          Expanded(key: const ValueKey('preview'), child: preview(context)),
        ],
      );
    },
  );
}

class _Ruler extends CustomPainter {
  const _Ruler();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = ForgeColors.muted
      ..isAntiAlias = false;
    canvas.drawRect(Rect.fromLTWH(0, 9, size.width, 1), ink);
    for (var x = 0; x <= 100; x += 10) {
      final height = switch (x) {
        0 || 100 => 10.0,
        50 => 7.0,
        _ => 4.0,
      };
      final left = x == 100 ? size.width - 1 : x.toDouble();
      canvas.drawRect(
        Rect.fromLTWH(left, size.height - height, 1, height),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_Ruler oldDelegate) => false;
}

class _Sidebar extends StatefulWidget {
  const _Sidebar({required this.buildMenu});
  final Widget Function(Key) buildMenu;
  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  final scroll = ScrollController();
  final initial = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = initial.currentContext;
      if (target != null)
        Scrollable.ensureVisible(
          target,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: Scrollbar(
      controller: scroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.only(right: ForgeSpacing.sm),
        child: widget.buildMenu(initial),
      ),
    ),
  );
}
