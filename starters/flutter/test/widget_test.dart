import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickforge_brand/pickforge_brand.dart';
import 'package:{{PRODUCT_SNAKE}}/main.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'loading, failure, retry and success (reduced motion: $reduced)',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduced);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        await tester.pumpWidget(const App());
        expect(find.text('Not synced'), findsOneWidget);

        await tester.tap(find.text('Sync'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(ForgeProgress), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.byType(ForgeRetry), findsOneWidget);
        expect(
          find.text('No connection. Sync stopped at 50%.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Retry'));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text('Up to date'), findsOneWidget);
        if (reduced) {
          final switcher = tester.widget<AnimatedSwitcher>(
            find.byType(AnimatedSwitcher),
          );
          expect(switcher.duration, Duration.zero);
        }
      },
    );
  }
}
