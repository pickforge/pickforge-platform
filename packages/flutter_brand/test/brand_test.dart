import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickforge_brand/pickforge_brand.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../tool/sync_tokens.dart' as sync;
import '../example/lib/main.dart' show Gallery;

Widget host(Widget child, {bool reduced = false, double scale = 1}) =>
    MaterialApp(
      theme: const ForgeTheme().data,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduced,
          textScaler: TextScaler.linear(scale),
        ),
        child: page!,
      ),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  setUpAll(() async {
    for (final (family, file) in [
      ('GFS Didot', 'GFSDidot'),
      ('Geist', 'Geist'),
      ('IBM Plex Mono', 'IBMPlexMono'),
    ]) {
      final loader = FontLoader('packages/pickforge_brand/$family')
        ..addFont(rootBundle.load('assets/fonts/$file-Regular.ttf'));
      await loader.load();
    }
  });
  test(
    'Generated tokens match the pinned snapshot and theme uses explicit colors',
    () {
      expect(File('lib/src/tokens.g.dart').readAsStringSync(), sync.snapshot());
      expect(
        File('lib/src/theme.dart').readAsStringSync(),
        isNot(contains('fromSeed')),
      );
      expect(const ForgeTheme().data.colorScheme.primary, ForgeColors.marble);
      expect(ForgeColors.scrim, const Color(0xA30A0A0B));
      final scheme = const ForgeTheme().data.colorScheme;
      expect(scheme.surface, const Color(0xFF222225));
      expect(scheme.surfaceContainer, const Color(0xFF352C29));
      expect(scheme.surfaceContainerHigh, const Color(0xFF353538));
      expect(scheme.surfaceContainerHighest, const Color(0xFF47403E));
      expect(scheme.error, const Color(0xFFF2777A));
      expect(ForgeColors.field, const Color(0xFF47423F));
      expect(ForgeMotion.easeForge, const Cubic(0.28, 0.76, 0.24, 1));
      expect(ForgeMotion.panel, const Duration(milliseconds: 560));
    },
  );
  test('Interface roles keep tabular Geist and code uses IBM Plex Mono', () {
    final theme = const ForgeTheme().data.textTheme;
    for (final style in [
      ForgeTheme.label,
      ForgeTheme.value,
      ForgeTheme.stateLabel,
      ForgeTheme.sectionLabel,
      theme.labelSmall!,
      theme.labelMedium!,
      theme.labelLarge!,
    ]) {
      expect(style.fontFamily, 'packages/pickforge_brand/Geist');
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    }
    expect(ForgeTheme.sectionLabel.letterSpacing, .88);
    expect(
      ForgeTheme.code.fontFamily,
      'packages/pickforge_brand/IBM Plex Mono',
    );
  });

  testWidgets('Selector exposes zero counts and selects the tapped segment', (
    tester,
  ) async {
    var index = 0;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => ForgeMarbleSelector(
            segments: const [
              ForgeMarbleSegment('Open', count: 3),
              ForgeMarbleSegment('Done', count: 0),
            ],
            selectedIndex: index,
            onChanged: (next) => setState(() => index = next),
          ),
        ),
      ),
    );
    expect(find.text('0'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Done')),
      isSemantics(value: '0', isSelected: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Open')),
      isSemantics(isSelected: false),
    );
  });

  testWidgets(
    'Underline tabs announce each detail and move the line with selection',
    (tester) async {
      var index = 0;
      Widget tabs({double scale = 1, bool reduced = false}) => host(
        SizedBox(
          width: 369,
          child: StatefulBuilder(
            builder: (context, setState) => ForgeUnderlineTabs(
              segments: const [
                ForgeUnderlineSegment('All', detail: '20 conversations'),
                ForgeUnderlineSegment('Needs attention', detail: '3 requests'),
                ForgeUnderlineSegment('Unread', detail: '4+ messages'),
              ],
              selectedIndex: index,
              onChanged: (next) => setState(() => index = next),
            ),
          ),
        ),
        scale: scale,
        reduced: reduced,
      );
      await tester.pumpWidget(tabs());
      final line = find.descendant(
        of: find.byType(AnimatedPositionedDirectional),
        matching: find.byType(DecoratedBox),
      );
      final start = tester.getCenter(line);
      expect(
        tester.getSemantics(find.bySemanticsLabel('All, 20 conversations')),
        isSemantics(isButton: true, isSelected: true, hasTapAction: true),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await tester.tap(find.text('3 requests'));
      await tester.pump();
      await tester.pump(ForgeMotion.state ~/ 2);
      final middle = tester.getCenter(line);
      await tester.pumpAndSettle();
      expect(middle.dx, greaterThan(start.dx));
      expect(middle.dx, lessThan(tester.getCenter(line).dx));
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Needs attention, 3 requests'),
        ),
        isSemantics(isSelected: true, hasTapAction: true),
      );
      await tester.pumpWidget(tabs(scale: 2, reduced: true));
      expect(
        tester.getTopLeft(find.text('Needs attention')).dy,
        greaterThan(tester.getBottomLeft(find.text('All')).dy),
      );
      await tester.tap(find.text('Unread'));
      await tester.pump();
      expect(
        tester.getCenter(line).dy,
        greaterThan(tester.getBottomLeft(find.text('4+ messages')).dy),
      );
      expect(index, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Selector scrolls the chosen segment into view at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget selector(int index) => host(
      ForgeMarbleSelector(
        segments: const [
          ForgeMarbleSegment('Todos', count: 3),
          ForgeMarbleSegment('Decisões', count: 2),
          ForgeMarbleSegment('Pausados', count: 0),
        ],
        selectedIndex: index,
        onChanged: (_) {},
      ),
      scale: 2,
    );
    await tester.pumpWidget(selector(0));
    expect(tester.getRect(find.text('Pausados')).right, greaterThan(360));
    await tester.pumpWidget(selector(2));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Pausados')).right, lessThanOrEqualTo(360));
  });

  testWidgets('Row moves its value under the title at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(
        ForgeRow(title: 'Conectores', value: '3 conectados', onTap: () {}),
        scale: 2,
      ),
    );
    final title = tester.getRect(find.text('Conectores'));
    final value = tester.getRect(find.text('3 conectados'));
    expect(value.top, greaterThanOrEqualTo(title.bottom));
    expect(value.height, lessThan(ForgeTheme.value.fontSize! * 2 * 1.6));
  });

  testWidgets('Selector keeps each label on one line at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(
        ForgeMarbleSelector(
          segments: const [
            ForgeMarbleSegment('Todos', count: 3),
            ForgeMarbleSegment('Decisões', count: 2),
            ForgeMarbleSegment('Pausados', count: 0),
          ],
          selectedIndex: 0,
          onChanged: (_) {},
        ),
        scale: 2,
      ),
    );
    final oneLine = ForgeTheme.label.fontSize! * 2 * 1.6;
    for (final label in ['Todos', 'Decisões', 'Pausados']) {
      expect(tester.getSize(find.text(label)).height, lessThan(oneLine));
    }
  });

  testWidgets('Reduced motion swaps state and reveals the body immediately', (
    tester,
  ) async {
    Widget content(bool active) => host(
      Column(
        children: [
          ForgeStepTrack(
            steps: [active ? ForgeStepState.done : ForgeStepState.current],
            semanticLabel: 'Step one',
          ),
          ForgeMarbleSelector(
            segments: const [
              ForgeMarbleSegment('Open'),
              ForgeMarbleSegment('Done'),
            ],
            selectedIndex: active ? 1 : 0,
            onChanged: (_) {},
          ),
          ForgeMarbleToggle(label: 'Alerts', value: active, onChanged: (_) {}),
          ForgeExpandableRow(
            title: 'Notes',
            expanded: active,
            onChanged: (_) {},
            body: const Text('Details'),
          ),
          if (active)
            ForgeDecisionStage(
              bust: const SizedBox(),
              title: 'Draft',
              question: 'Keep draft?',
              counter: '1 of 2',
              primaryLabel: 'Keep',
              onPrimary: () {},
              quietLabel: 'Later',
              onQuiet: () {},
            ),
        ],
      ),
      reduced: true,
    );
    await tester.pumpWidget(content(false));
    await tester.pumpAndSettle();
    await tester.pumpWidget(content(true));
    expect(find.text('Details'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Alerts')),
      isSemantics(isToggled: true),
    );
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
  testWidgets('Press, keyboard activation, loading and disabled', (
    tester,
  ) async {
    var taps = 0;
    Widget button({bool loading = false, bool disabled = false}) => ForgeButton(
      label: 'Save',
      autofocus: true,
      onPressed: disabled ? null : () => taps++,
      loading: loading,
    );
    await tester.pumpWidget(host(button()));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(taps, 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Save')),
    );
    await tester.pump();
    await tester.pump(ForgeMotion.press);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, .94);
    await gesture.up();
    await tester.pumpAndSettle();
    for (final b in [button(loading: true), button(disabled: true)]) {
      await tester.pumpWidget(host(b, reduced: true));
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(taps, 2);
    }
  });
  testWidgets('Stable row, progress semantics and direct retry', (
    tester,
  ) async {
    var retries = 0;
    Widget row(ForgeModelState state) => host(
      ForgeModelRow(
        title: 'Small',
        state: state,
        onAction: () => retries++,
        progress: .4,
      ),
    );
    await tester.pumpWidget(row(ForgeModelState.available));
    final bounds = tester.getRect(find.byType(ForgeModelRow));
    expect(bounds.height, greaterThanOrEqualTo(68));
    await tester.pumpWidget(row(ForgeModelState.loading));
    expect(tester.getRect(find.byType(ForgeModelRow)), bounds);
    expect(
      tester.getSemantics(find.byType(LinearProgressIndicator)).value,
      '40%',
    );
    await tester.pumpWidget(row(ForgeModelState.failed));
    expect(find.text('Download failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });
  for (final reduced in [false, true]) {
    testWidgets('Panel restores focus after Escape, reduced=$reduced', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => ForgeButton(
              label: 'Open',
              focusNode: node,
              autofocus: true,
              onPressed: () => ForgePanel.show(
                context,
                builder: (context) => ForgeButton(
                  label: 'Back',
                  autofocus: true,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
          reduced: reduced,
        ),
      );
      await tester.pumpAndSettle();
      expect(node.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final y = tester.getCenter(find.text('Back')).dy;
      expect(node.hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      if (reduced) {
        expect(find.text('Back'), findsNothing);
      } else {
        expect(tester.getCenter(find.text('Back')).dy, greaterThan(y));
      }
      await tester.pumpAndSettle();
      expect(node.hasFocus, isTrue);
    });
  }

  setUpVisibility();
  testWidgets('Validation and recovery are readable and actionable', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Column(
          children: [
            const ForgeField(label: 'Name', error: 'Name is required'),
            ForgeRetry(message: 'Offline', onRetry: () {}),
          ],
        ),
        scale: 1.5,
      ),
    );
    expect(find.bySemanticsLabel('Name is required'), findsOneWidget);
    expect(find.bySemanticsLabel('Offline'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets(
    'Portrait steps at 8 fps and stops offscreen and under reduced motion',
    (tester) async {
      Widget portrait({
        bool active = true,
        bool reduced = false,
        bool hidden = false,
      }) => host(
        Offstage(
          offstage: hidden,
          child: ForgePortrait(state: ForgeBustState.thinking, active: active),
        ),
        reduced: reduced,
      );
      await tester.pumpWidget(portrait());
      await tester.pump();
      int ticks = 0;
      final paint = find.descendant(
        of: find.byType(ForgePortrait),
        matching: find.byType(CustomPaint),
      );
      tester.widget<CustomPaint>(paint).painter!.addListener(() => ticks++);
      await tester.pump(const Duration(milliseconds: 124));
      expect(ticks, 0);
      await tester.pump(const Duration(milliseconds: 1));
      expect(ticks, 1);
      await tester.pump(const Duration(milliseconds: 250));
      expect(ticks, 3);
      await tester.pumpWidget(portrait(hidden: true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(ticks, 3);
      await tester.pumpWidget(portrait(active: false));
      await tester.pump(const Duration(seconds: 1));
      expect(ticks, 3);
      await tester.pumpWidget(portrait(reduced: true));
      await tester.pump(const Duration(seconds: 1));
      expect(ticks, 3);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Fold and unfold preserve draft, focus and selection at large scale',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      tester.view.physicalSize = const Size(707, 780);
      await tester.pumpWidget(
        host(
          ForgeTwoPane(
            list: const Text('Selected'),
            detail: ForgeField(label: 'Message', focusNode: focus),
          ),
          scale: 1.5,
        ),
      );
      await tester.enterText(find.byType(TextField), 'Draft');
      for (final width in [360.0, 707.0]) {
        tester.view.physicalSize = Size(width, 780);
        await tester.pumpAndSettle();
        expect(
          find.text('Selected'),
          width == 707 ? findsOneWidget : findsNothing,
        );
        expect(find.text('Draft'), findsOneWidget);
        expect(focus.hasFocus, isTrue);
      }
      await tester.tap(find.text('Hide list'));
      await tester.pumpAndSettle();
      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Selected'), findsNothing);
    },
  );
  testWidgets(
    'Gallery supports narrow and wide screens, large type and setup',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final width in [360.0, 707.0]) {
        tester.view.physicalSize = Size(width, 900);
        for (final scale in [1.0, 1.5, 2.0]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await tester.pumpWidget(const Gallery());
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.tap(find.text('Download'));
      await tester.pump(ForgeMotion.panel);
      await tester.pump(ForgeMotion.panel);
      expect(find.text('Cancel'), findsOneWidget);
      await tester.tap(find.text('Download').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump(ForgeMotion.panel);
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump();
      expect(find.text('Connection lost'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Selected'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    },
  );
}

void setUpVisibility() {
  final controller = VisibilityDetectorController.instance;
  final original = controller.updateInterval;
  setUp(() => controller.updateInterval = Duration.zero);
  tearDown(() => controller.updateInterval = original);
}
