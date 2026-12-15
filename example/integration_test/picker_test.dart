import 'package:example/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Open the example and browse the device library', (tester) async {
    app.main();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Picker'));
    await tester.pumpAndSettle(const Duration(milliseconds: 200),
        EnginePhase.sendSemanticsUpdate, const Duration(seconds: 45));
    expect(find.text('Media Picker'), findsOneWidget);
    const access = String.fromEnvironment('ACCESS', defaultValue: 'full');
    if (access == 'denied') {
      expect(find.textContaining('Allow library'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Allow library'), findsOneWidget);
    } else {
      if (access == 'limited') {
        expect(find.text('Limited library access'), findsOneWidget);
      } else {
        expect(find.text('Limited library access'), findsNothing);
      }
      for (final name in ['Images', 'All', 'Images']) {
        await tester.tap(find.text(name));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Select multiple'));
      await tester.pumpAndSettle();
      final first = find.byKey(const ValueKey('tile-0'));
      expect(first, findsOneWidget,
          reason: 'Seed the library with an accessible image.');
      await tester.tap(first);
      await tester.pumpAndSettle();
      expect(find.text('1/10'), findsOneWidget);
      await tester.tap(find.byTooltip('Preview selection 1'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close preview'), findsOneWidget);
      expect(find.text('Preview unavailable'), findsNothing);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Clear selection'));
      await tester.pumpAndSettle();
      expect(find.text('0/10'), findsOneWidget);
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ElevatedButton, 'Picker'), findsOneWidget);
  });
}
