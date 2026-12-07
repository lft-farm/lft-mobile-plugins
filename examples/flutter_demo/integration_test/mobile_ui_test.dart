import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile_ui_demo/main.dart';

const _list = Key('journal-list');
const _lake = Key('open-lake');
const _hills = Key('open-hills');
const _morning = Key('open-morning');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('open a scrolled entry and restore the list position', (
    tester,
  ) async {
    await _launch(tester);
    final scrollable = find.descendant(
      of: find.byKey(_list),
      matching: find.byType(Scrollable),
    );
    final entry = find.byKey(_morning);
    await tester.dragUntilVisible(entry, scrollable, const Offset(0, -120));
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(scrollable).position;
    final offset = position.pixels;
    expect(offset, greaterThan(0));

    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-morning')), findsOneWidget);

    // Exercise Flutter's platform route dispatch independently of the app bar.
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byKey(_list), findsOneWidget);
    expect(position.pixels, closeTo(offset, 0.5));
  });

  for (final releaseFirstPointerFirst in [true, false]) {
    final releaseOrder = releaseFirstPointerFirst ? 'A then B' : 'B then A';
    testWidgets('overlapping taps open only one page ($releaseOrder)', (
      tester,
    ) async {
      await _launch(tester);
      final first = await tester.createGesture();
      final second = await tester.createGesture();

      await first.down(tester.getCenter(find.byKey(_lake)));
      await second.down(tester.getCenter(find.byKey(_hills)));
      if (releaseFirstPointerFirst) {
        await first.up();
        await second.up();
      } else {
        await second.up();
        await first.up();
      }
      await tester.pumpAndSettle();

      final expected = releaseFirstPointerFirst ? 'lake' : 'hills';
      expect(find.byKey(ValueKey('detail-$expected')), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byKey(_list), findsOneWidget);
      expect(find.byKey(const Key('detail-lake')), findsNothing);
      expect(find.byKey(const Key('detail-hills')), findsNothing);

      await tester.tap(find.byKey(_hills));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('detail-hills')), findsOneWidget);
    });
  }

  testWidgets('cancelled touch does not open a page', (tester) async {
    await _launch(tester);
    final cancelled = await tester.createGesture();
    final tap = await tester.createGesture();
    await cancelled.down(tester.getCenter(find.byKey(_lake)));
    await tap.down(tester.getCenter(find.byKey(_hills)));
    await cancelled.cancel();
    await tap.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-hills')), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(_list), findsOneWidget);
  });

  testWidgets('reduced motion keeps navigation and skips the photo Hero', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);

    await _launch(tester);
    expect(find.byType(Hero), findsNothing);
    await tester.tap(find.byKey(_lake));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail-lake')), findsOneWidget);
    expect(find.byType(Hero), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(_list), findsOneWidget);
  });
}

Future<void> _launch(WidgetTester tester) async {
  await tester.pumpWidget(const MobileUiDemo());
  await tester.pumpAndSettle();
}
