import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/screens/elderly/health_history_screen.dart';

void main() {
  testWidgets('history categories narrow the list and All Logs restores it', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HealthHistoryScreen()));
    for (final label in ['SpO₂', 'Alerts', 'Heart Rate', 'All Logs']) {
      await tester.tap(find.widgetWithText(ChoiceChip, label));
      await tester.pumpAndSettle();
      expect(find.text('98%'), ['SpO₂', 'All Logs'].contains(label) ? findsOneWidget : findsNothing);
      expect(find.text('74 BPM'), ['Heart Rate', 'All Logs'].contains(label) ? findsOneWidget : findsNothing);
      if (label == 'Alerts') {
        expect(find.text('104 BPM'), findsOneWidget);
        expect(find.text('Sudden Movement'), findsOneWidget);
      }
    }
    expect(find.byTooltip('Export PDF'), findsNothing);
  });

  testWidgets('large text fits narrow history rows', (tester) async {
    tester.view.physicalSize = const Size(320, 710);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: const HealthHistoryScreen(),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
