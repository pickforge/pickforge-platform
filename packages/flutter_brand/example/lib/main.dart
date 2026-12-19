import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

import 'fennecs.dart';

void main() => runApp(const Gallery());

class Gallery extends StatefulWidget {
  const Gallery({super.key});
  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  bool reduced = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: const ForgeTheme().data,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reduced || MediaQuery.disableAnimationsOf(context),
      ),
      child: child!,
    ),
    home: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(ForgeSpacing.inset),
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Reduce motion'),
                value: reduced,
                onChanged: (v) => setState(() => reduced = v),
              ),
              const Expanded(
                child: bool.fromEnvironment('FENNECS')
                    ? FennecGallery()
                    : ForgeTwoPane(list: _Conversations(), detail: _Models()),
              ),
            ],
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
  const _Models();
  @override
  State<_Models> createState() => _ModelsState();
}

class _ModelsState extends State<_Models> {
  ForgeModelState state = ForgeModelState.available;
  int step = 0;
  Timer? clock;
  final action = FocusNode();
  @override
  void dispose() {
    clock?.cancel();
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
    } else if (!setup) {
      setState(() => step = 9);
    }
  }

  void start() {
    setState(() => state = ForgeModelState.loading);
    clock = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      setState(() {
        step++;
        if (step == 10) {
          timer.cancel();
          state = ForgeModelState.interrupted;
        } else if (step == 16) {
          timer.cancel();
          state = ForgeModelState.failed;
        } else if (step >= 20) {
          timer.cancel();
          state = ForgeModelState.selected;
        }
      });
      if (step == 10) decide(setup: false);
    });
  }

  void handleAction() {
    if (state == ForgeModelState.available) {
      decide(setup: true);
      return;
    }
    if (state == ForgeModelState.loading) {
      clock?.cancel();
      setState(() => state = ForgeModelState.interrupted);
      return;
    }
    start();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      if (state == ForgeModelState.loading)
        const SingleActivator(LogicalKeyboardKey.escape): handleAction,
    },
    child: ListView(
      padding: const EdgeInsets.all(ForgeSpacing.sm),
      children: [
        Text('Models', style: Theme.of(context).textTheme.headlineLarge),
        Text(switch (state) {
          ForgeModelState.available => 'No models installed',
          ForgeModelState.loading => 'Downloading ${step * 5}%',
          ForgeModelState.interrupted => 'Paused at ${step * 5}%',
          ForgeModelState.failed => 'Paused at ${step * 5}%',
          ForgeModelState.selected => 'Installed',
          ForgeModelState.disabled => 'Unavailable',
        }, style: ForgeTheme.stateLabel),
        ForgeModelRow(
          title: 'Lalia Small',
          progress: step / 20,
          state: state,
          error: 'Connection lost',
          focusNode: action,
          onAction: state == ForgeModelState.selected ? null : handleAction,
        ),
        const ForgeModelRow(
          title: 'Lalia Large',
          state: ForgeModelState.disabled,
          onAction: null,
        ),
        if (state == ForgeModelState.selected)
          ForgeButton(
            label: 'Reset demo',
            onPressed: () => setState(() {
              step = 0;
              state = ForgeModelState.available;
            }),
          ),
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
    ),
  );
}
