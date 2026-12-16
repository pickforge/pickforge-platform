import 'package:flutter/material.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

void main() => runApp(const App());

/// Reports progress from 0 to 1 and throws on failure.
typedef Load = Future<void> Function(
  int attempt,
  ValueChanged<double> onProgress,
);

/// The first attempt fails halfway so the recovery path is visible.
Future<void> simulatedLoad(int attempt, ValueChanged<double> onProgress) async {
  for (var step = 1; step <= 10; step++) {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (attempt == 1 && step == 6) throw StateError('No connection');
    onProgress(step / 10);
  }
}

class App extends StatelessWidget {
  const App({super.key, this.load = simulatedLoad});
  final Load load;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '{{PRODUCT_NAME}}',
    debugShowCheckedModeBanner: false,
    theme: const ForgeTheme().data,
    home: Home(load: load),
  );
}

enum Phase { idle, loading, failed, done }

class Home extends StatefulWidget {
  const Home({super.key, required this.load});
  final Load load;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Phase phase = Phase.idle;
  double progress = 0;
  int attempt = 0;

  Future<void> start() async {
    setState(() {
      attempt++;
      phase = Phase.loading;
      progress = 0;
    });
    try {
      await widget.load(attempt, (value) {
        if (mounted) setState(() => progress = value);
      });
      if (mounted) setState(() => phase = Phase.done);
    } catch (_) {
      if (mounted) setState(() => phase = Phase.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).round();
    final status = switch (phase) {
      Phase.idle => const Text('Not synced', key: ValueKey(Phase.idle)),
      Phase.loading => ForgeProgress(
        key: const ValueKey(Phase.loading),
        value: progress,
        label: 'Syncing',
      ),
      Phase.failed => ForgeRetry(
        key: const ValueKey(Phase.failed),
        message: 'No connection. Sync stopped at $percent%.',
        onRetry: start,
      ),
      Phase.done => Semantics(
        key: const ValueKey(Phase.done),
        liveRegion: true,
        child: const Text('Up to date'),
      ),
    };
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(ForgeSpacing.inset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ForgeSpacing.xl,
            children: [
              Text(
                '{{PRODUCT_NAME}}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              AnimatedSwitcher(
                duration: forgeDuration(context, ForgeMotion.state),
                switchInCurve: ForgeMotion.easeForge,
                child: status,
              ),
              if (phase != Phase.failed)
                ForgeButton(
                  label: phase == Phase.done ? 'Synced' : 'Sync',
                  loading: phase == Phase.loading,
                  onPressed: phase == Phase.idle ? start : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
