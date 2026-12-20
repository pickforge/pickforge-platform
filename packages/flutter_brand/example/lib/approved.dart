import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

class ApprovedControls extends StatefulWidget {
  const ApprovedControls({super.key});
  @override
  State<ApprovedControls> createState() => _ApprovedControlsState();
}

class _ApprovedControlsState extends State<ApprovedControls> {
  final name = TextEditingController(text: 'Calíope');
  final focus = FocusNode();
  var saved = ('Calíope', false);
  var notifications = false;
  var scale = ForgeControlScale.original;
  var tab = 0;
  bool? saving;
  bool? result;
  String? error;
  Timer? action;
  Timer? transfer;
  int percent = 0;
  ShortcutRegistryEntry? escape;

  void submit(bool save) {
    if (saving != null) return;
    if (save && name.text.trim().isEmpty) {
      setState(() => error = 'Name is required');
      focus.requestFocus();
      return;
    }
    focus.unfocus();
    action?.cancel();
    setState(() {
      error = null;
      saving = save;
      result = null;
    });
    action = Timer(const Duration(milliseconds: 850), () {
      setState(() {
        if (save) {
          saved = (name.text, notifications);
        } else {
          name.text = saved.$1;
          notifications = saved.$2;
        }
        saving = null;
        result = save;
      });
      action = Timer(
        const Duration(milliseconds: 1200),
        () => setState(() => result = null),
      );
    });
  }

  void stop() {
    transfer?.cancel();
    transfer = null;
    escape?.dispose();
    escape = null;
  }

  void cancel() {
    stop();
    setState(() => percent = 0);
  }

  void start() {
    stop();
    escape = ShortcutRegistry.of(context).addAll({
      const SingleActivator(LogicalKeyboardKey.escape): VoidCallbackIntent(
        cancel,
      ),
    });
    setState(() {
      percent = 0;
      transfer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
        setState(() {
          percent = timer.tick.clamp(0, 100);
          if (percent == 100) stop();
        });
      });
    });
  }

  @override
  void dispose() {
    action?.cancel();
    stop();
    name.dispose();
    focus.dispose();
    super.dispose();
  }

  Widget button(bool save) {
    final label = saving == save
        ? (save ? 'Saving…' : 'Cancelling…')
        : result == save
        ? (save ? 'Saved' : 'Cancelled')
        : (save ? 'Save' : 'Cancel');
    return Semantics(
      liveRegion: true,
      child: ForgeButton(
        label: label,
        softCorners: scale,
        style: save ? ForgeButtonStyle.primary : ForgeButtonStyle.secondary,
        onPressed: saving == null ? () => submit(save) : null,
      ),
    );
  }

  Widget general() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: scale.gap,
    children: [
      ForgeField(
        label: 'Name',
        controller: name,
        focusNode: focus,
        error: error,
        relief: scale,
        enabled: saving == null,
        onChanged: (_) => setState(() {
          error = null;
          result = null;
        }),
      ),
      ForgeSwitchRow(
        label: 'Notifications',
        value: notifications,
        scale: scale,
        onChanged: saving != null
            ? null
            : (value) => setState(() {
                notifications = value;
                result = null;
              }),
      ),
      LayoutBuilder(
        builder: (context, box) {
          final half = (box.maxWidth - scale.gap) / 2;
          // Reserve space for “Cancelling…” before either action starts.
          final font = MediaQuery.textScalerOf(context).scale(scale.fontSize);
          final width = half >= 6.5 * font + 2 * scale.gap
              ? half
              : box.maxWidth;
          return Wrap(
            spacing: scale.gap,
            runSpacing: ForgeSpacing.sm,
            children: [
              for (final save in [true, false])
                SizedBox(width: width, child: button(save)),
            ],
          );
        },
      ),
    ],
  );

  Widget downloads() {
    final active = transfer != null;
    final done = percent == 100;
    final status = active || done
        ? '$percent% · ${466 * percent ~/ 100} / 466 MB'
        : '466 MB';
    return LayoutBuilder(
      builder: (context, box) {
        final stacked =
            box.maxWidth < MediaQuery.textScalerOf(context).scale(360);
        final info = Row(
          children: [
            ForgeProgressRing(
              value: percent / 100,
              child: const ForgeLasca(size: 28, active: false),
            ),
            SizedBox(width: scale.gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lalia Small',
                    style: ForgeTheme.label.copyWith(fontSize: scale.fontSize),
                  ),
                  Text(status, style: ForgeTheme.value),
                ],
              ),
            ),
          ],
        );
        return Flex(
          direction: stacked ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: stacked
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          spacing: scale.gap,
          children: [
            stacked ? info : Expanded(child: info),
            ForgeButton(
              label: active
                  ? 'Cancel'
                  : done
                  ? 'Replay'
                  : 'Download',
              softCorners: scale,
              style: active
                  ? ForgeButtonStyle.secondary
                  : ForgeButtonStyle.primary,
              onPressed: active ? cancel : start,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(ForgeSpacing.sm),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: scale.gap,
          children: [
            Text('Controls', style: Theme.of(context).textTheme.headlineLarge),
            ForgeElasticSelector(
              labels: const ['Original', 'Compact'],
              selectedIndex: scale.index,
              scale: scale,
              onChanged: (i) =>
                  setState(() => scale = ForgeControlScale.values[i]),
            ),
            ForgeElasticSelector(
              labels: const ['General', 'Downloads'],
              selectedIndex: tab,
              underline: true,
              scale: scale,
              onChanged: (i) => setState(() => tab = i),
            ),
            if (tab == 0) general() else downloads(),
          ],
        ),
      ),
    ),
  );
}
