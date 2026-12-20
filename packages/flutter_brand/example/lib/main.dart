import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

import 'catalogue.dart';
import 'fennecs.dart';

void main() {
  final query = Uri.base.queryParameters;
  runApp(
    Gallery(
      initialCase: query['scenario'],
      initialView:
          query['view'] ??
          (const bool.fromEnvironment('FENNECS') ? 'fennecs' : null),
      initialComponent: query['component'],
    ),
  );
}

enum _Scenario {
  normal('Daily use'),
  setup('First setup'),
  block('Wi-Fi loss'),
  fail('Failure');

  const _Scenario(this.label);
  final String label;
}

class Gallery extends StatefulWidget {
  const Gallery({
    super.key,
    this.initialCase,
    this.initialComponent,
    this.initialView,
  });
  final String? initialComponent;
  final String? initialCase;
  final String? initialView;
  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  bool reduced = false;
  late int section = switch (widget.initialCase) {
    'approved' => 3,
    null => widget.initialView == 'approved' ? 2 : 0,
    _ => 1,
  };
  late GalleryItem item = GalleryItem.values.firstWhere(
    (entry) => entry.name == widget.initialComponent,
    orElse: () => GalleryItem.button,
  );
  late _Scenario scenario = _Scenario.values.firstWhere(
    (item) => item.name == widget.initialCase,
    orElse: () => _Scenario.normal,
  );
  int replay = 0;

  bool get showFennecs =>
      widget.initialCase == null &&
      widget.initialComponent == null &&
      widget.initialView == 'fennecs';

  Widget toolbar(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final shortLabels =
        width < 440 || MediaQuery.textScalerOf(context).scale(15) > 22;
    final sections = ForgeMarbleSelector(
      segments: [
        ForgeMarbleSegment(
          shortLabels ? 'UI kit' : 'Components',
          count: !shortLabels && width >= 896
              ? GalleryItem.values.length
              : null,
        ),
        ForgeMarbleSegment(shortLabels ? 'Tests' : 'In testing'),
        ForgeMarbleSegment(shortLabels ? 'Ready' : 'Approved'),
        ForgeMarbleSegment(shortLabels ? 'Demos' : 'Examples'),
      ],
      selectedIndex: section,
      onChanged: (value) => setState(() => section = value),
    );
    final controls = Row(
      children: [
        Expanded(
          child: ExcludeSemantics(
            child: InkWell(
              canRequestFocus: false,
              onTap: () => setState(() => reduced = !reduced),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ForgeSpacing.touchTargetMin,
                ),
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Reduce motion'),
                ),
              ),
            ),
          ),
        ),
        ForgeMarbleToggle(
          label: 'Reduce motion',
          value: reduced,
          onChanged: (value) => setState(() => reduced = value),
        ),
        const SizedBox(width: ForgeSpacing.sm),
        ForgeButton(
          label: 'Reset',
          style: ForgeButtonStyle.secondary,
          onPressed: () => setState(() => replay++),
        ),
      ],
    );
    if (showFennecs) return controls;
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 860 &&
            MediaQuery.textScalerOf(context).scale(15) < 21) {
          return Row(
            children: [
              Expanded(child: sections),
              const SizedBox(width: ForgeSpacing.xxxl),
              SizedBox(width: 308, child: controls),
            ],
          );
        }
        return Column(
          children: [
            sections,
            const SizedBox(height: ForgeSpacing.sm),
            controls,
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pickforge Flutter',
    debugShowCheckedModeBanner: false,
    // Keep the mobile reference size even on desktop browsers.
    theme: const ForgeTheme().data.copyWith(
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reduced || MediaQuery.disableAnimationsOf(context),
      ),
      child: child!,
    ),
    home: Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: Padding(
              padding: const EdgeInsets.all(ForgeSpacing.inset),
              child: Column(
                children: [
                  Builder(builder: toolbar),
                  const SizedBox(height: ForgeSpacing.lg),
                  Expanded(
                    child: showFennecs
                        ? FennecGallery(key: ValueKey(replay))
                        : switch (section) {
                            0 => Catalogue(
                              item: item,
                              replay: replay,
                              select: (next) => setState(() => item = next),
                            ),
                            1 => _Models(
                              key: ValueKey(replay),
                              scenario: scenario,
                              onScenario: (value) =>
                                  setState(() => scenario = value),
                            ),
                            2 => ListView(
                              padding: const EdgeInsets.all(ForgeSpacing.sm),
                              children: [
                                Builder(
                                  builder: (context) => Text(
                                    'Approved',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge,
                                  ),
                                ),
                                const SizedBox(height: ForgeSpacing.xl),
                                const Text('No components approved yet.'),
                              ],
                            ),
                            _ => ForgeTwoPane(
                              key: ValueKey(replay),
                              list: const _Conversations(),
                              detail: const _Models(),
                            ),
                          },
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

class _Conversations extends StatefulWidget {
  const _Conversations();
  @override
  State<_Conversations> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversations> {
  int selected = 0;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(ForgeSpacing.sm),
    children: [
      Text('Conversations', style: Theme.of(context).textTheme.headlineLarge),
      for (final (i, name) in ['Calliope', 'Hermes'].indexed)
        ListTile(
          selected: i == selected,
          selectedTileColor: ForgeColors.selection,
          title: Text(name),
          onTap: () => setState(() => selected = i),
        ),
      for (var i = 0; i < 2; i++)
        Offstage(
          offstage: i != selected,
          child: ForgeField(
            label: 'Draft for ${i == 0 ? 'Calliope' : 'Hermes'}',
          ),
        ),
    ],
  );
}

class _Models extends StatefulWidget {
  const _Models({super.key, this.scenario, this.onScenario});

  // The approved example plays the complete journey.
  final _Scenario? scenario;
  final ValueChanged<_Scenario>? onScenario;
  @override
  State<_Models> createState() => _ModelsState();
}

class _ModelsState extends State<_Models> {
  ForgeModelState state = ForgeModelState.available;
  int step = 0;
  Timer? clock;
  ShortcutRegistryEntry? escape;
  final action = FocusNode();

  bool runs(_Scenario scenario) =>
      widget.scenario == null || widget.scenario == scenario;

  @override
  void didUpdateWidget(_Models oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scenario != widget.scenario) resetDownload();
  }

  void stop() {
    clock?.cancel();
    escape?.dispose();
    escape = null;
  }

  void resetDownload() {
    stop();
    step = 0;
    state = ForgeModelState.available;
  }

  @override
  void dispose() {
    stop();
    action.dispose();
    super.dispose();
  }

  Future<void> decide({required bool setup}) async {
    action.requestFocus();
    final accepted = await ForgePanel.show<bool>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ForgePortrait(
            state: ForgeBustState.needsYou,
            label: 'Calliope',
          ),
          Text(
            setup
                ? 'Download Lalia Small?'
                : 'Wi-Fi disconnected. Continue on mobile data?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: ForgeSpacing.lg),
          Wrap(
            spacing: ForgeSpacing.sm,
            runSpacing: ForgeSpacing.sm,
            children: [
              ForgeButton(
                label: 'Cancel',
                autofocus: true,
                style: ForgeButtonStyle.secondary,
                onPressed: () => Navigator.pop(context, false),
              ),
              ForgeButton(
                label: setup ? 'Download' : 'Continue',
                style: ForgeButtonStyle.approval,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (accepted == true) {
      start();
    } else if (!setup && widget.scenario == null) {
      setState(() => step = 9);
      action.requestFocus();
    } else {
      cancel();
    }
  }

  void cancel() {
    action.requestFocus();
    setState(resetDownload);
  }

  void start() {
    action.requestFocus();
    setState(() => state = ForgeModelState.loading);
    // Escape stays active when focus moves to the gallery controls.
    escape = ShortcutRegistry.of(context).addAll({
      const SingleActivator(LogicalKeyboardKey.escape): VoidCallbackIntent(
        handleAction,
      ),
    });
    clock = Timer.periodic(const Duration(milliseconds: 250), (_) {
      setState(() {
        step++;
        if (step == 10 && runs(_Scenario.block)) {
          stop();
          state = ForgeModelState.interrupted;
        } else if (step == 16 && runs(_Scenario.fail)) {
          stop();
          state = ForgeModelState.failed;
        } else if (step >= 20) {
          stop();
          state = ForgeModelState.selected;
        }
      });
      if (state == ForgeModelState.interrupted) decide(setup: false);
    });
  }

  void handleAction() {
    if (state == ForgeModelState.available && runs(_Scenario.setup)) {
      decide(setup: true);
      return;
    }
    if (state == ForgeModelState.loading) {
      if (widget.scenario == null) {
        stop();
        setState(() => state = ForgeModelState.interrupted);
      } else {
        cancel();
      }
      return;
    }
    start();
  }

  String? get actionLabel => widget.scenario == null
      ? null
      : switch (state) {
          ForgeModelState.available => 'Start',
          ForgeModelState.loading => 'Cancel',
          ForgeModelState.selected => 'Done',
          _ => null,
        };

  Widget scenarioSelector(_Scenario scenario) => Wrap(
    spacing: ForgeSpacing.sm,
    runSpacing: ForgeSpacing.sm,
    children: [
      for (final item in _Scenario.values)
        Semantics(
          selected: item == scenario,
          child: ForgeButton(
            label: item.label,
            style: item == scenario
                ? ForgeButtonStyle.primary
                : ForgeButtonStyle.secondary,
            onPressed: () => widget.onScenario!(item),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(ForgeSpacing.sm),
    children: [
      if (widget.scenario case final scenario?) ...[
        Text('LALIA', style: ForgeTheme.sectionLabel),
        const SizedBox(height: ForgeSpacing.xs),
        Text(
          'Simulated download',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: ForgeSpacing.lg),
        scenarioSelector(scenario),
        const SizedBox(height: ForgeSpacing.xl),
      ] else
        Text('Models', style: Theme.of(context).textTheme.headlineLarge),
      Text(switch (state) {
        ForgeModelState.available =>
          runs(_Scenario.setup) ? 'No models installed' : 'Ready',
        ForgeModelState.loading => 'Downloading ${step * 5}%',
        ForgeModelState.interrupted ||
        ForgeModelState.failed => 'Paused at ${step * 5}%',
        ForgeModelState.selected => 'Installed',
        ForgeModelState.disabled => 'Unavailable',
      }, style: ForgeTheme.stateLabel),
      ForgeModelRow(
        title: 'Lalia Small',
        progress: step / 20,
        state: state,
        error: 'Connection lost',
        actionLabel: actionLabel,
        focusNode: action,
        onAction: state == ForgeModelState.selected ? null : handleAction,
      ),
      ForgeModelRow(
        title: 'Lalia Large',
        actionLabel: widget.scenario == null ? null : 'Locked',
        state: ForgeModelState.disabled,
        onAction: null,
      ),
      if (widget.scenario == null) ...[
        const SizedBox(height: ForgeSpacing.xl),
        Wrap(
          spacing: ForgeSpacing.lg,
          runSpacing: ForgeSpacing.lg,
          children: [
            const ForgeLasca(),
            for (final pose in ForgeBustState.values)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ForgePortrait(size: 64, state: pose),
                  Text(
                    pose == ForgeBustState.needsYou ? 'needs you' : pose.name,
                    style: ForgeTheme.stateLabel,
                  ),
                ],
              ),
          ],
        ),
      ],
    ],
  );
}
