import 'dart:async';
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
  testWidgets(
    'Fennec state changes settle and reduced motion stops the active clock',
    (tester) async {
      Widget scene(
        ForgeFennecState state, {
        bool reduced = false,
        bool animate = true,
      }) => host(
        ForgeFennec(
          character: ForgeFennecCharacter.caliope,
          state: state,
          animate: animate,
        ),
        reduced: reduced,
      );
      await tester.pumpWidget(scene(ForgeFennecState.idle));
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(scene(ForgeFennecState.listening));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(scene(ForgeFennecState.thinking));
      await tester.pump(const Duration(milliseconds: 75));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(scene(ForgeFennecState.thinking, reduced: true));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(scene(ForgeFennecState.speaking, animate: false));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(scene(ForgeFennecState.speaking));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(scene(ForgeFennecState.success));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 4),
      );
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets('Scrolling offscreen and hiding a Fennec pause its clock', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    Widget scene(bool hidden) => host(
      Offstage(
        offstage: hidden,
        child: SizedBox(
          height: 160,
          child: SingleChildScrollView(
            controller: scroll,
            child: const Column(
              children: [
                ForgeFennec(
                  character: ForgeFennecCharacter.radar,
                  state: ForgeFennecState.writing,
                ),
                SizedBox(height: 420),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(scene(false));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    scroll.jumpTo(200);
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    scroll.jumpTo(0);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(scene(true));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(scene(false));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
  });

  testWidgets(
    'Every Fennec paints in compact and illustrated form during a gesture',
    (tester) async {
      for (final character in ForgeFennecCharacter.values) {
        await tester.pumpWidget(
          host(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ForgeFennec(
                  character: character,
                  compact: true,
                  size: const Size.square(24),
                  animate: false,
                ),
                ForgeFennec(
                  character: character,
                  state: ForgeFennecState.attention,
                  primary: Colors.white,
                  secondary: Colors.white,
                ),
              ],
            ),
          ),
        );
        for (final ms in [0, 320, 370, 510, 580]) {
          await tester.pump(Duration(milliseconds: ms));
          expect(tester.takeException(), isNull, reason: character.label);
        }
      }
      expect(
        tester.getSize(find.byType(ForgeFennec).first),
        const Size.square(24),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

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
      expect(scheme.error, const Color(0xFFF3787B));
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

  testWidgets('The finished ring follows the motion of the active theme', (
    tester,
  ) async {
    for (final theme in [
      const ForgeTheme(),
      const ForgeTheme.brasaEditorial(),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(theme.panel),
          theme: theme.data,
          home: const Center(child: ForgeProgressRing(value: 1)),
        ),
      );
      await tester.pump(theme.panel - const Duration(milliseconds: 20));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.hasRunningAnimations, isFalse);
    }
  });
  testWidgets('A sheet clears the system bar or the keyboard, never both', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(369, 905);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    late BuildContext page;
    double? seen;
    await tester.pumpWidget(
      MaterialApp(
        theme: const ForgeTheme().data,
        home: Builder(
          builder: (context) {
            page = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    unawaited(
      ForgePanel.sheet<void>(
        page,
        ownScroll: true,
        builder: (context) {
          seen = MediaQuery.viewInsetsOf(context).bottom;
          return const SizedBox(key: ValueKey('body'), height: 200);
        },
      ),
    );
    await tester.pumpAndSettle();
    double bottom() =>
        tester.getBottomLeft(find.byKey(const ValueKey('body'))).dy;
    expect(bottom(), 905 - 34);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    tester.view.padding = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect((bottom(), seen), (905 - 300, 0));
  });
  testWidgets('The open ring turns, and stands still under reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(host(const ForgeProgressRing(label: 'Carregando')));
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
    await tester.pumpWidget(
      host(const ForgeProgressRing(label: 'Carregando'), reduced: true),
    );
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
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
  test('Brasa keeps ember readable on selection after accent changes', () {
    final theme = const ForgeTheme.brasaEditorial().withAccent(
      ForgeColors.marble,
    );
    final contrast =
        (ForgeColors.ember.computeLuminance() + .05) /
        (theme.selection.computeLuminance() + .05);
    expect(contrast, greaterThanOrEqualTo(4.5));
    expect(theme.data.colorScheme.surface, ForgeBrasaEditorial.ground);
  });

  testWidgets('Scaled buttons expose the whole tap target to accessibility', (
    tester,
  ) async {
    for (final scale in ForgeControlScale.values) {
      await tester.pumpWidget(
        host(
          ForgeButton(
            label: 'Save',
            scale: scale,
            autofocus: true,
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      final button = find.byType(ForgeButton);
      final paint = find.descendant(
        of: button,
        matching: find.byType(Material),
      );
      final ring = find.descendant(
        of: button,
        matching: find.byType(DecoratedBox),
      );
      expect(
        tester.getRect(ring.last),
        tester.getRect(paint).inflate(ForgeFocus.width + ForgeFocus.offset),
      );
    }
  });

  testWidgets('Compact paint keeps the outer 48 dp tappable', (tester) async {
    var taps = 0;
    for (final (size, style, height) in [
      (ForgeButtonSize.compact, ForgeButtonStyle.primary, 40),
      (ForgeButtonSize.compact, ForgeButtonStyle.secondary, 38),
      (ForgeButtonSize.stage, ForgeButtonStyle.primary, 44),
    ]) {
      await tester.pumpWidget(
        host(
          ForgeButton(
            label: 'Save',
            onPressed: () => taps++,
            size: size,
            style: style,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byType(ForgeButton);
      final paint = find.descendant(
        of: button,
        matching: find.byType(Material),
      );
      expect(tester.getSize(paint).height, height);
      expect(tester.getSize(find.byType(FilledButton)).height, height);
      expect(tester.getSize(button).height, 48);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.tapAt(tester.getTopLeft(button) + const Offset(30, 1));
    }
    expect(taps, 3);
  });

  testWidgets('The stage keeps the fuse visible while actions scroll at 200%', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 320,
          height: 300,
          child: ForgeDecisionStage.stage(
            bust: const SizedBox(),
            title: 'Send the draft?',
            question: 'Check the address.',
            counter: '1 de 3',
            deadline: '26 minutes left',
            remaining: .5,
            primaryLabel: 'Send once',
            onPrimary: () {},
            quietLabel: 'Later',
            onQuiet: () => taps++,
          ),
        ),
        reduced: true,
        scale: 2,
      ),
    );
    final fuse = find.descendant(
      of: find.byType(ForgeDecisionStage),
      matching: find.byType(FractionallySizedBox),
    );
    final rect = tester.getRect(fuse);
    expect(
      tester
          .getSize(find.descendant(of: fuse, matching: find.byType(ColoredBox)))
          .width,
      160,
    );
    await tester.ensureVisible(find.text('Later'));
    await tester.tap(find.text('Later'));
    expect(taps, 1);
    expect(tester.getRect(fuse), rect);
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
    // Apps name the busy state in their own language.
    await tester.pumpWidget(
      host(
        ForgeButton(
          label: 'Entrar',
          size: ForgeButtonSize.stage,
          onPressed: () {},
          loading: true,
          loadingLabel: 'Carregando',
        ),
        reduced: true,
      ),
    );
    final node = tester.getSemantics(find.byType(ForgeButton));
    expect(node.value, 'Carregando');
    expect(find.bySemanticsLabel('Entrar'), findsOneWidget);
    expect(node.getSemanticsData().maxValue, isNull);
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
  for (final (name, show, reduced) in [
    ('Panel', ForgePanel.show<void>, false),
    ('Panel', ForgePanel.show<void>, true),
    ('Sheet', ForgePanel.sheet<void>, false),
    ('Sheet', ForgePanel.sheet<void>, true),
  ]) {
    testWidgets('$name restores focus after Escape, reduced=$reduced', (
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
              onPressed: () => show(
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
      await tester.pump(const Duration(milliseconds: 200));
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
  testWidgets(
    'Fields keep native defaults and forward explicit input options',
    (tester) async {
      await tester.pumpWidget(host(const ForgeField(label: 'Name')));
      final field = find.byType(TextField);
      final plain = tester.widget<TextField>(field);
      expect(plain.autofillHints, isEmpty);
      expect(plain.autocorrect, isNull);

      var completions = 0;
      await tester.pumpWidget(
        host(
          ForgeField(
            scale: ForgeControlScale.compact,
            label: 'Passcode',
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.password],
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            onEditingComplete: () => completions++,
          ),
        ),
      );
      final input = tester.widget<EditableText>(find.byType(EditableText));
      expect(input.obscureText, isTrue);
      expect(input.keyboardType, TextInputType.number);
      expect(input.autofillHints, [AutofillHints.password]);
      expect(input.autocorrect, isFalse);
      expect(input.enableSuggestions, isFalse);
      await tester.enterText(field, '1234');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(completions, 1);
    },
  );

  testWidgets('Next moves focus and Done submits the second value once', (
    tester,
  ) async {
    final submissions = <String>[];
    await tester.pumpWidget(
      host(
        Column(
          children: [
            const ForgeField(
              label: 'Spelling',
              scale: ForgeControlScale.original,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
            ),
            ForgeField(
              label: 'Pronunciation',
              textInputAction: TextInputAction.done,
              onSubmitted: submissions.add,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final keyboard = tester.testTextInput;
    expect(
      keyboard.setClientArgs!['textCapitalization'],
      'TextCapitalization.sentences',
    );
    expect(keyboard.setClientArgs!['inputAction'], 'TextInputAction.next');
    keyboard.enterText('Aurora');
    await keyboard.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(keyboard.setClientArgs!['inputAction'], 'TextInputAction.done');
    keyboard.enterText('Aurore');
    await keyboard.receiveAction(TextInputAction.done);
    expect(submissions, ['Aurore']);
  });

  testWidgets('Switch icon and subtitle share one accessible action', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 320,
          child: ForgeSwitchRow(
            label: 'Sound',
            scale: ForgeControlScale.compact,
            subtitle: 'Play a sound on completion',
            leading: const Icon(Icons.music_note, semanticLabel: 'Decorative'),
            value: false,
            onChanged: changes.add,
          ),
        ),
        scale: 2,
        reduced: true,
      ),
    );
    final row = tester.getRect(find.byType(ForgeSwitchRow));
    final subtitle = find.text('Play a sound on completion');
    expect(
      row.bottom - tester.getBottomLeft(subtitle).dy,
      greaterThanOrEqualTo(ForgeSpacing.xs),
    );
    expect(find.bySemanticsLabel(RegExp('Decorative')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(r'Sound\s+Play a sound on completion')),
      findsOneWidget,
    );
    await tester.tapAt(tester.getCenter(find.byIcon(Icons.music_note)));
    await tester.tap(subtitle);
    expect(changes, [true, true]);
  });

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
    'Character gallery resets the selection and keeps reduced motion',
    (tester) async {
      await tester.pumpWidget(const Gallery(initialView: 'fennecs'));
      await tester.tap(find.byTooltip('Radar'));
      await tester.pumpAndSettle();
      expect(find.text('Radar'), findsOneWidget);
      await tester.tap(find.text('Reduce motion'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text(ForgeFennecCharacter.caliope.label), findsOneWidget);
      expect(
        MediaQuery.disableAnimationsOf(
          tester.element(find.byType(ForgeFennec).first),
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'Approved preserves edits across scale, width and tabs and restores the saved values',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 850);
      await tester.pumpWidget(const Gallery(initialView: 'approved'));
      final field = find.byType(TextField);
      final save = find.widgetWithText(ForgeButton, 'Save');
      final cancel = find.widgetWithText(ForgeButton, 'Cancel');
      void checkActions(double width) {
        for (final action in [save, cancel]) {
          expect(tester.getSize(action), Size(width, 48));
        }
        expect(tester.getTopLeft(save).dy, tester.getTopLeft(cancel).dy);
      }

      checkActions(252);
      expect(find.text('Calíope'), findsOneWidget);
      await tester.enterText(field, ' ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Name is required'), findsOneWidget);
      await tester.enterText(field, 'Luna');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Compact'));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.bySemanticsLabel('Original'));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.bySemanticsLabel('Compact'));
      await tester.pumpAndSettle();
      checkActions(254);
      tester.view.physicalSize = const Size(360, 900);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Downloads'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('General'));
      await tester.pumpAndSettle();
      expect(find.text('Luna'), findsOneWidget);
      expect(
        tester.widget<ForgeSwitchRow>(find.byType(ForgeSwitchRow)).value,
        isTrue,
      );
      expect(
        tester.getTopLeft(cancel).dy,
        greaterThan(tester.getBottomLeft(save).dy),
      );
      for (final action in [save, cancel]) {
        expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      }
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      expect(
        tester
            .widget<ForgeButton>(find.widgetWithText(ForgeButton, 'Cancel'))
            .onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Saved'), findsOneWidget);
      await tester.enterText(field, 'Draft');
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ForgeSwitchRow>(find.byType(ForgeSwitchRow)).value,
        isFalse,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(find.text('Cancelling…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('Luna'), findsOneWidget);
      expect(
        tester.widget<ForgeSwitchRow>(find.byType(ForgeSwitchRow)).value,
        isTrue,
      );
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'Approved download cancels, finishes, replays and resets with reduced motion',
    (tester) async {
      await tester.pumpWidget(const Gallery(initialView: 'approved'));
      await tester.tap(find.text('Reduce motion'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Downloads'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Download'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('50% · 233 / 466 MB'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.tap(find.text('Download'));
      await tester.pump(const Duration(seconds: 4));
      expect(
        tester.widget<ForgeProgressRing>(find.byType(ForgeProgressRing)).value,
        1,
      );
      expect(find.text('100% · 466 / 466 MB'), findsOneWidget);
      await tester.tap(find.text('Replay'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(find.text('Download'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Calíope'), findsOneWidget);
      expect(
        MediaQuery.disableAnimationsOf(tester.element(find.byType(ForgeField))),
        isTrue,
      );
    },
  );
  testWidgets('Gallery keeps mobile button sizes and a 100 px ruler on Linux', (
    tester,
  ) async {
    await tester.pumpWidget(const Gallery());
    await tester.tap(find.text('Approved'));
    await tester.pumpAndSettle();
    expect(find.text('Controls'), findsOneWidget);
    await tester.tap(find.text('Examples'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgeTwoPane), findsOneWidget);
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    for (final (name, height) in [('Primary', 48), ('Approve', 64)]) {
      final button = find.widgetWithText(FilledButton, name);
      expect(tester.getSize(button).height, height);
    }
    expect(
      tester.getSize(find.byKey(const ValueKey('scale-ruler'))).width,
      100,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('Gallery opens the narrow picker and resets only the sample', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 780);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const Gallery());
    expect(find.text('ForgeButton'), findsOneWidget);
    await tester.tap(find.text('All components'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(20));
    await tester.ensureVisible(find.text('Expandable row'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expandable row'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Review the title'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgeExpandableRow), findsOneWidget);
    expect(find.textContaining('Review the title'), findsNothing);
  });

  testWidgets(
    'Gallery reveals a deep link and keeps motion settings across components',
    (tester) async {
      await tester.pumpWidget(const Gallery(initialComponent: 'lasca'));
      await tester.pump();
      expect(find.text('Lasca').hitTestable(), findsNWidgets(2));
      await tester.tap(find.text('Reduce motion'));
      await tester.pump();
      await tester.ensureVisible(find.text('Text field'));
      await tester.pump();
      await tester.tap(find.text('Text field'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ForgeMarbleToggle>(find.byType(ForgeMarbleToggle)).value,
        isTrue,
      );
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a title'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Meeting notes');
      await tester.pumpAndSettle();
      expect(find.text('Valid title'), findsOneWidget);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final (width, scale) in [
        (390.0, 1.0),
        (1000.0, 1.0),
        (1000.0, 2.0),
      ]) {
        tester.view.physicalSize = Size(width, 800);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        expect(find.text('Meeting notes'), findsOneWidget);
        expect(find.text('Valid title'), findsOneWidget);
      }
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Meeting notes'), findsNothing);
    },
  );

  testWidgets('Gallery cancels in place and clears progress on a new case', (
    tester,
  ) async {
    await tester.pumpWidget(const Gallery(initialCase: 'normal'));
    final row = find.text('Lalia Large');
    final position = tester.getTopLeft(row);
    final action = tester
        .widget<ForgeModelRow>(find.byType(ForgeModelRow).first)
        .focusNode!;
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text('Downloading 15%'), findsOneWidget);
    final toggle = find.byType(ForgeMarbleToggle);
    Focus.of(
      tester.element(
        find
            .descendant(of: toggle, matching: find.byType(AnimatedContainer))
            .first,
      ),
    ).requestFocus();
    await tester.pump();
    expect(action.hasFocus, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(tester.widget<ForgeMarbleToggle>(toggle).value, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(action.hasFocus, isTrue);
    expect(find.text('Start'), findsOneWidget);
    expect(tester.getTopLeft(row), position);

    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Failure'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Ready'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Connection lost'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Installed'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(find.text('Ready'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Gallery restores focus when a Wi-Fi decision is dismissed', (
    tester,
  ) async {
    await tester.pumpWidget(const Gallery(initialCase: 'block'));
    expect(find.bySemanticsLabel('Reduce motion'), findsOneWidget);
    await tester.tap(find.text('Reduce motion'));
    await tester.pump();
    expect(
      tester.widget<ForgeMarbleToggle>(find.byType(ForgeMarbleToggle)).value,
      isTrue,
    );
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump();
    expect(find.text('Continue'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
    expect(
      tester
          .widget<ForgeModelRow>(find.byType(ForgeModelRow).first)
          .focusNode!
          .hasFocus,
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Gallery supports narrow and wide screens, large type and setup',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final width in [360.0, 707.0]) {
        tester.view.physicalSize = Size(width, 900);
        for (final scale in [1.0, 1.5, 2.0]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await tester.pumpWidget(const Gallery(initialCase: 'approved'));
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
  test('Living marble relief frames headgear, keeps resting 0 fps, and respects reduced motion', () {
    // Synthetic bust with a high crest (top y=4) and clear black margins.
    const sw = 44;
    const sh = 52;
    final pixels = Uint8List(sw * sh);
    for (var y = 4; y < 48; y++) {
      for (var x = 10; x < 34; x++) {
        pixels[y * sw + x] = (x > 26 ? 120 : 210);
      }
    }
    // A deep shadow under the nose is enclosed by marble.
    for (var y = 21; y <= 25; y++) {
      pixels.fillRange(y * sw + 20, y * sw + 25, 0);
    }
    final surface = ForgeStatueSurface.fromGrayscale(
      pixels: pixels,
      srcWidth: sw,
      srcHeight: sh,
      targetWidth: 32,
      targetHeight: 32,
      eyes: const [Offset(19, 18), Offset(26, 19)],
    );
    expect(surface.eyesNorm, hasLength(2));
    // Crest near the top must survive square avatar framing.
    expect(surface.alpha[3 * 32 + 16], greaterThan(0.5));
    expect(surface.alpha[19 * 32 + 16], 1);
    // Outside silhouette stays transparent.
    expect(surface.alpha[0], 0);

    final idleRgba = renderForgeStatueReliefRgba(
      surface: surface,
      light: ForgeStatueMotion.lightFor(
        state: ForgeBustState.idle,
        timeSeconds: 0,
        reduced: false,
      ),
      marble: ForgeColors.marble,
      ember: ForgeColors.ember,
    );
    final activeRgba = renderForgeStatueReliefRgba(
      surface: surface,
      light: ForgeStatueMotion.lightFor(
        state: ForgeBustState.needsYou,
        timeSeconds: 0,
        reduced: false,
      ),
      marble: ForgeColors.marble,
      ember: ForgeColors.ember,
    );
    expect(idleRgba[3], 0);
    // Premultiplied alpha invariant: every RGB byte must stay <= alpha.
    for (var i = 0; i < idleRgba.length; i += 4) {
      final a = idleRgba[i + 3];
      expect(idleRgba[i], lessThanOrEqualTo(a));
      expect(idleRgba[i + 1], lessThanOrEqualTo(a));
      expect(idleRgba[i + 2], lessThanOrEqualTo(a));
    }
    // Missing eyes omit gaze instead of guessing wrong positions.
    final noEyes = ForgeStatueSurface.fromGrayscale(
      pixels: pixels,
      srcWidth: sw,
      srcHeight: sh,
      targetWidth: 32,
      targetHeight: 32,
    );
    expect(noEyes.eyesNorm, isEmpty);
    // Active forge bounce adds warmth on the right silhouette edge compared to idle.
    var rightEmberDelta = 0;
    for (var y = 8; y < 24; y++) {
      for (var x = 16; x < 31; x++) {
        final i = (y * 32 + x) * 4;
        if (activeRgba[i + 3] > 128 &&
            activeRgba[i] - activeRgba[i + 2] >
                idleRgba[i] - idleRgba[i + 2] + 20) {
          rightEmberDelta++;
        }
      }
    }
    expect(rightEmberDelta, greaterThan(0));

    // Resting states never tick; active states tick; completion settles back to 0 fps.
    expect(
      ForgeStatueMotion.needsTick(
        state: ForgeBustState.idle,
        age: Duration.zero,
        reduced: false,
      ),
      isFalse,
    );
    expect(
      ForgeStatueMotion.needsTick(
        state: ForgeBustState.sleeping,
        age: Duration.zero,
        reduced: false,
      ),
      isFalse,
    );
    expect(
      ForgeStatueMotion.needsTick(
        state: ForgeBustState.thinking,
        age: Duration.zero,
        reduced: false,
      ),
      isTrue,
    );
    expect(
      ForgeStatueMotion.needsTick(
        state: ForgeBustState.idle,
        age: const Duration(milliseconds: 200),
        reduced: false,
        completing: true,
      ),
      isTrue,
    );
    expect(
      ForgeStatueMotion.needsTick(
        state: ForgeBustState.idle,
        age: ForgeStatueMotion.completionDuration,
        reduced: false,
        completing: true,
      ),
      isFalse,
    );
    // Reduced motion stops ticking while preserving static orbital cue when working.
    expect(
      ForgeStatueMotion.needsTick(
        state: ForgeBustState.thinking,
        age: Duration.zero,
        reduced: true,
      ),
      isFalse,
    );
    final redWork = ForgeStatueMotion.sample(
      state: ForgeBustState.thinking,
      age: Duration.zero,
      time: const Duration(seconds: 2),
      reduced: true,
    );
    expect(redWork.showOrbit, isTrue);
    expect(redWork.angleDeg, 0);
  });

  testWidgets(
    'ForgeLivingStatue busts that share a relief keep painting after one leaves',
    (tester) async {
      addTearDown(clearSharedForgeStatueReliefs);
      final pixels = Uint8List(40 * 48)..fillRange(8 * 40, 40 * 40, 190);
      final surface = ForgeStatueSurface.fromGrayscale(
        pixels: pixels,
        srcWidth: 40,
        srcHeight: 48,
        targetWidth: 56,
        targetHeight: 56,
        eyes: const [Offset(17, 18), Offset(24, 18)],
      );
      Future<void> pumpBusts(List<int> keys) async {
        await tester.pumpWidget(
          host(
            Column(
              children: [
                for (final i in keys)
                  ForgeLivingStatue(
                    key: ValueKey(i),
                    surface: surface,
                    size: const Size.square(56),
                  ),
              ],
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      // The first bust shades the relief and the second takes a clone.
      // Dropping the first must not dispose the image the second paints.
      await pumpBusts([0]);
      await pumpBusts([0, 1]);
      await pumpBusts([1]);
      await pumpBusts([1, 2]);
      clearSharedForgeStatueReliefs();
      await pumpBusts([2]);
      expect(tester.takeException(), isNull);
      expect(find.byType(ForgeLivingStatue), findsOneWidget);
    },
  );

  testWidgets(
    'ForgeLivingStatue rests at 0 fps, pauses offscreen, plays completion once, and stops under reduced motion',
    (tester) async {
      addTearDown(clearSharedForgeStatueReliefs);
      const sw = 40;
      const sh = 48;
      final pixels = Uint8List(sw * sh);
      for (var y = 4; y < 44; y++) {
        for (var x = 8; x < 32; x++) {
          pixels[y * sw + x] = 190;
        }
      }
      final surface = ForgeStatueSurface.fromGrayscale(
        pixels: pixels,
        srcWidth: sw,
        srcHeight: sh,
        targetWidth: 56,
        targetHeight: 56,
        eyes: const [Offset(17, 18), Offset(24, 18)],
      );
      final scroll = ScrollController();
      addTearDown(scroll.dispose);

      Future<void> pumpStatue({
        required ForgeBustState state,
        bool reduced = false,
      }) async {
        await tester.pumpWidget(
          host(
            SingleChildScrollView(
              controller: scroll,
              child: Column(
                children: [
                  ForgeLivingStatue(
                    surface: surface,
                    size: const Size.square(56),
                    state: state,
                    hasAttentionCue: true,
                  ),
                  const SizedBox(height: 1200),
                ],
              ),
            ),
            reduced: reduced,
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      RenderLivingStatue render() => tester.renderObject<RenderLivingStatue>(
        find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_LivingStatueLeaf',
        ),
      );

      // Resting idle stays at 0 fps.
      await pumpStatue(state: ForgeBustState.idle);
      final r = render();
      expect(r.isTicking, isFalse);
      final idleBefore = r.tickCount;
      await tester.pump(const Duration(milliseconds: 200));
      expect(r.tickCount, idleBefore);

      // Active thinking ticks smoothly while visible and pauses offscreen.
      await pumpStatue(state: ForgeBustState.thinking);
      expect(r.isTicking, isTrue);
      final workBefore = r.tickCount;
      await tester.pump(const Duration(milliseconds: 100));
      expect(r.tickCount, greaterThan(workBefore));

      scroll.jumpTo(400);
      await tester.pump();
      await tester.pump();
      expect(r.isTicking, isFalse);

      scroll.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(r.isTicking, isTrue);

      // Returning active -> idle triggers one-shot completion beat, then locks at 0 fps.
      await pumpStatue(state: ForgeBustState.idle);
      expect(r.isCompleting, isTrue);
      expect(r.isTicking, isTrue);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(r.isCompleting, isFalse);
      expect(r.isTicking, isFalse);

      // Reduced motion never ticks even while active.
      await pumpStatue(state: ForgeBustState.thinking, reduced: true);
      expect(r.isTicking, isFalse);
    },
  );
}

void setUpVisibility() {
  final controller = VisibilityDetectorController.instance;
  final original = controller.updateInterval;
  setUp(() => controller.updateInterval = Duration.zero);
  tearDown(() => controller.updateInterval = original);
}
