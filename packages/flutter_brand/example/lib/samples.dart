import 'package:flutter/material.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

Widget choices(List<String> labels, int selected, ValueChanged<int> change) =>
    Wrap(
      spacing: ForgeSpacing.sm,
      runSpacing: ForgeSpacing.sm,
      children: [
        for (final (i, label) in labels.indexed)
          Semantics(
            selected: selected == i,
            child: ForgeButton(
              label: label,
              style: selected == i
                  ? ForgeButtonStyle.primary
                  : ForgeButtonStyle.secondary,
              onPressed: () => change(i),
            ),
          ),
      ],
    );

Widget sample(Widget child, [List<Widget> controls = const []]) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: ForgeSpacing.lg,
  children: [
    Material(
      color: ForgeColors.brandBlack,
      borderRadius: BorderRadius.circular(ForgeRadii.card),
      child: Padding(
        padding: const EdgeInsets.all(ForgeSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 140),
          child: Center(child: child),
        ),
      ),
    ),
    ...controls,
  ],
);

class Buttons extends StatefulWidget {
  const Buttons({super.key});
  @override
  State<Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<Buttons> {
  int mode = 0;
  ForgeButtonSize size = ForgeButtonSize.standard;
  String? pressed;
  int count = 0;

  Widget button(ForgeButtonStyle style) {
    final label = switch (style) {
      ForgeButtonStyle.circle => 'Add',
      ForgeButtonStyle.approval => 'Approve',
      _ => style.name[0].toUpperCase() + style.name.substring(1),
    };
    return ForgeButton(
      label: label,
      style: style,
      size: size,
      icon: style == ForgeButtonStyle.circle ? const Icon(Icons.add) : null,
      loading: mode == 1,
      onPressed: mode == 2
          ? null
          : () => setState(() {
              pressed = label;
              count++;
            }),
    );
  }

  @override
  Widget build(BuildContext context) => sample(
    Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: ForgeSpacing.md,
      runSpacing: ForgeSpacing.lg,
      children: ForgeButtonStyle.values.map(button).toList(),
    ),
    [
      choices(
        ['Enabled', 'Loading', 'Disabled'],
        mode,
        (i) => setState(() => mode = i),
      ),
      choices(
        ['Standard', 'Compact', 'Stage'],
        size.index,
        (i) => setState(() => size = ForgeButtonSize.values[i]),
      ),
      if (pressed != null) Text('$pressed · $count', style: ForgeTheme.value),
    ],
  );
}

class FieldSample extends StatefulWidget {
  const FieldSample({super.key});
  @override
  State<FieldSample> createState() => _FieldSampleState();
}

class _FieldSampleState extends State<FieldSample> {
  String value = '';
  bool checked = false;

  @override
  Widget build(BuildContext context) => sample(
    ForgeField(
      label: 'Title',
      error: checked && value.isEmpty ? 'Enter a title' : null,
      onChanged: (text) => setState(() => value = text.trim()),
    ),
    [
      Wrap(
        children: [
          ForgeButton(
            label: 'Validate',
            onPressed: () => setState(() => checked = true),
          ),
        ],
      ),
      if (checked && value.isNotEmpty) const Text('Valid title'),
    ],
  );
}

class ToggleSample extends StatefulWidget {
  const ToggleSample({super.key});
  @override
  State<ToggleSample> createState() => _ToggleSampleState();
}

class _ToggleSampleState extends State<ToggleSample> {
  bool enabled = true;
  bool on = false;

  @override
  Widget build(BuildContext context) => sample(
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ExcludeSemantics(
            child: InkWell(
              canRequestFocus: false,
              onTap: enabled ? () => setState(() => on = !on) : null,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: ForgeSpacing.lg),
                child: Text('Alerts'),
              ),
            ),
          ),
        ),
        const SizedBox(width: ForgeSpacing.md),
        ForgeMarbleToggle(
          label: 'Alerts',
          value: on,
          onChanged: enabled ? (v) => setState(() => on = v) : null,
        ),
      ],
    ),
    [
      choices(
        ['Enabled', 'Disabled'],
        enabled ? 0 : 1,
        (i) => setState(() => enabled = i == 0),
      ),
    ],
  );
}

class SelectionSample extends StatefulWidget {
  const SelectionSample({super.key, this.tabs = false});
  final bool tabs;
  @override
  State<SelectionSample> createState() => _SelectionSampleState();
}

class _SelectionSampleState extends State<SelectionSample> {
  int selected = 0;
  int mode = 0;

  void choose(int index) => setState(() => selected = index);

  @override
  Widget build(BuildContext context) {
    final change = mode == 1 ? null : choose;
    return sample(
      widget.tabs
          ? ForgeUnderlineTabs(
              segments: const [
                ForgeUnderlineSegment('Inbox', detail: '8 notes'),
                ForgeUnderlineSegment('Pinned', detail: '2 notes'),
                ForgeUnderlineSegment('Archive', detail: '0 notes'),
              ],
              selectedIndex: selected,
              onChanged: change,
            )
          : ForgeMarbleSelector(
              segments: [
                ForgeMarbleSegment('All', count: mode == 2 ? null : 8),
                ForgeMarbleSegment('Open', count: mode == 2 ? null : 2),
                ForgeMarbleSegment('Done', count: mode == 2 ? null : 0),
              ],
              selectedIndex: selected,
              onChanged: change,
            ),
      [
        choices(
          ['Enabled', 'Disabled', if (!widget.tabs) 'No counts'],
          mode,
          (i) => setState(() => mode = i),
        ),
      ],
    );
  }
}

class Panes extends StatefulWidget {
  const Panes({super.key});
  @override
  State<Panes> createState() => _PanesState();
}

class _PanesState extends State<Panes> {
  int selected = 0;
  static const titles = ['Ideas', 'Plans'];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 360,
    child: ForgeTwoPane(
      showDetail: false,
      list: ListView(
        primary: false,
        children: [
          for (final (index, title) in titles.indexed)
            ListTile(
              selected: selected == index,
              selectedTileColor: ForgeColors.selection,
              title: Text(title),
              onTap: () => setState(() => selected = index),
            ),
        ],
      ),
      detail: ListView(
        primary: false,
        padding: const EdgeInsets.all(ForgeSpacing.md),
        children: [
          for (final (index, title) in titles.indexed)
            Offstage(
              offstage: selected != index,
              child: ForgeField(label: '$title draft'),
            ),
        ],
      ),
    ),
  );
}

class RowSample extends StatefulWidget {
  const RowSample({super.key, this.expandable = false});
  final bool expandable;
  @override
  State<RowSample> createState() => _RowSampleState();
}

class _RowSampleState extends State<RowSample> {
  bool open = false;
  int mode = 0;

  @override
  Widget build(BuildContext context) => sample(
    widget.expandable
        ? ForgeExpandableRow(
            title: 'Notes',
            value: '2',
            expanded: open,
            onChanged: (value) => setState(() => open = value),
            body: const Text('Review the title\nCheck the keyboard shortcut'),
          )
        : ForgeRow(
            title: 'Inbox',
            subtitle: mode == 1 ? null : 'Unread notes',
            value: open ? '0' : '8',
            leading: mode == 1 ? null : const ForgeLasca(size: 32),
            onTap: mode == 2 ? null : () => setState(() => open = !open),
          ),
    [
      if (!widget.expandable)
        choices(
          ['Full', 'Simple', 'Read only'],
          mode,
          (i) => setState(() => mode = i),
        ),
    ],
  );
}

class ModelSample extends StatefulWidget {
  const ModelSample({super.key});
  @override
  State<ModelSample> createState() => _ModelSampleState();
}

class _ModelSampleState extends State<ModelSample> {
  ForgeModelState state = ForgeModelState.available;
  void choose(ForgeModelState value) => setState(() => state = value);

  @override
  Widget build(BuildContext context) => sample(
    ForgeModelRow(
      title: 'Small',
      state: state,
      progress: .45,
      onAction: switch (state) {
        ForgeModelState.disabled || ForgeModelState.selected => null,
        ForgeModelState.loading => () => choose(ForgeModelState.interrupted),
        _ => () => choose(ForgeModelState.loading),
      },
    ),
    [
      choices(
        [for (final value in ForgeModelState.values) value.name],
        state.index,
        (i) => choose(ForgeModelState.values[i]),
      ),
    ],
  );
}

class ProgressSample extends StatefulWidget {
  const ProgressSample({super.key, this.steps = false});
  final bool steps;
  @override
  State<ProgressSample> createState() => _ProgressSampleState();
}

class _ProgressSampleState extends State<ProgressSample> {
  int value = 1;
  int mode = 0;

  ForgeStepState status(int index) {
    if (index < value) return ForgeStepState.done;
    if (index > value) return ForgeStepState.pending;
    return mode == 2 ? ForgeStepState.blocked : ForgeStepState.current;
  }

  @override
  Widget build(BuildContext context) => sample(
    widget.steps
        ? ForgeStepTrack(
            steps: List.generate(4, status),
            semanticLabel: '$value of 4 complete',
            ember: mode == 1,
          )
        : ForgeProgress(value: value / 4),
    [
      choices(
        ['0%', '25%', '50%', '75%', '100%'],
        value,
        (i) => setState(() => value = i),
      ),
      if (widget.steps)
        choices(
          ['Marble', 'Ember', 'Blocked'],
          mode,
          (i) => setState(() => mode = i),
        ),
    ],
  );
}

class RetrySample extends StatefulWidget {
  const RetrySample({super.key});
  @override
  State<RetrySample> createState() => _RetrySampleState();
}

class _RetrySampleState extends State<RetrySample> {
  bool failed = true;
  @override
  Widget build(BuildContext context) => sample(
    failed
        ? ForgeRetry(
            message: 'Connection lost',
            onRetry: () => setState(() => failed = false),
          )
        : const Text('Connected'),
    [
      choices(
        ['Offline', 'Online'],
        failed ? 0 : 1,
        (i) => setState(() => failed = i == 0),
      ),
    ],
  );
}

class RingSample extends StatefulWidget {
  const RingSample({super.key});
  @override
  State<RingSample> createState() => _RingSampleState();
}

class _RingSampleState extends State<RingSample> {
  int mode = 0;
  @override
  Widget build(BuildContext context) {
    final value = [null, .6, 1.0][mode];
    return sample(
      Wrap(
        spacing: ForgeSpacing.xl,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final size in [46.0, 28.0, 20.0])
            ForgeProgressRing(value: value, size: size, label: 'Loading'),
        ],
      ),
      [
        choices(
          ['Open-ended', '60%', 'Done'],
          mode,
          (i) => setState(() => mode = i),
        ),
      ],
    );
  }
}

class NoticeSample extends StatefulWidget {
  const NoticeSample({super.key});
  @override
  State<NoticeSample> createState() => _NoticeSampleState();
}

class _NoticeSampleState extends State<NoticeSample> {
  int mode = 0;
  bool busy = false;
  @override
  Widget build(BuildContext context) => sample(
    switch (mode) {
      0 => ForgeNotice.empty(
        'No custom words yet',
        detail: 'Add a name to guide the transcription.',
        action: 'Add a word',
        onAction: () {},
      ),
      1 => ForgeNotice.error(
        'The list did not load',
        retry: 'Retry',
        busy: busy,
        onRetry: () => setState(() => busy = true),
      ),
      _ => const ForgeNotice.offline('Offline. Showing what was saved.'),
    },
    [
      choices(
        ['Empty', 'Error', 'Offline'],
        mode,
        (i) => setState(() {
          mode = i;
          busy = false;
        }),
      ),
    ],
  );
}

class PanelSample extends StatefulWidget {
  const PanelSample({super.key, this.sheet = false});
  final bool sheet;
  @override
  State<PanelSample> createState() => _PanelSampleState();
}

class _PanelSampleState extends State<PanelSample> {
  String? result;

  Future<void> open() async {
    final show = widget.sheet ? ForgePanel.sheet<bool> : ForgePanel.show<bool>;
    final answer = await show(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: ForgeSpacing.lg,
        children: [
          Text(
            'Keep this draft?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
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
                label: 'Keep',
                style: ForgeButtonStyle.approval,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ],
      ),
    );
    if (mounted) setState(() => result = answer == true ? 'Kept' : 'Dismissed');
  }

  @override
  Widget build(BuildContext context) => sample(
    ForgeButton(label: 'Open panel', onPressed: open),
    [if (result case final value?) Text(value)],
  );
}

class DecisionSample extends StatefulWidget {
  const DecisionSample({super.key});
  @override
  State<DecisionSample> createState() => _DecisionSampleState();
}

class _DecisionSampleState extends State<DecisionSample> {
  bool stage = false;
  String? answer;

  void choose(String? value) => setState(() => answer = value);

  Widget decision() {
    const bust = ForgePortrait(
      state: ForgeBustState.needsYou,
      label: 'Calliope',
    );
    const question = 'Keep the changes to this draft?';
    void keep() => choose('Kept');
    void later() => choose('Deferred');
    if (!stage) {
      return ForgeDecisionStage(
        bust: bust,
        title: 'Draft',
        question: question,
        counter: '1 of 2',
        primaryLabel: 'Keep',
        onPrimary: keep,
        quietLabel: 'Later',
        onQuiet: later,
      );
    }
    return Theme(
      data: const ForgeTheme.brasaEditorial().data,
      child: SizedBox(
        height: 440,
        child: ForgeDecisionStage.stage(
          bust: bust,
          title: 'Draft',
          question: question,
          counter: '1 of 2',
          deadline: '30 seconds left',
          remaining: .5,
          details: const Text('Title and summary'),
          primaryLabel: 'Keep',
          onPrimary: keep,
          quietLabel: 'Later',
          onQuiet: later,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: ForgeSpacing.lg,
    children: [
      choices(
        ['Card', 'Full stage'],
        stage ? 1 : 0,
        (i) => setState(() {
          stage = i == 1;
          answer = null;
        }),
      ),
      if (answer case final text?)
        sample(Text(text), [
          ForgeButton(label: 'Replay', onPressed: () => choose(null)),
        ])
      else
        decision(),
    ],
  );
}
