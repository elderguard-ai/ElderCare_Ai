import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/screens/emergency/emergency_alerts_log_screen.dart';
import 'package:elder_guard_app/models/emergency_event.dart';

void main() {
  testWidgets('severity, resolution and details come from the selected event', (tester) async {
    EmergencyEvent event(String id, EventSeverity severity, bool resolved) => EmergencyEvent(
      id: id,
      title: 'Alert $id',
      description: 'Test record',
      timestamp: DateTime(2026, 1, 1),
      severity: severity,
      location: 'Demo',
      resolved: resolved,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EmergencyAlertsLogScreen(
          events: [event('A', EventSeverity.critical, false), event('B', EventSeverity.high, true)],
        ),
      ),
    );
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('HIGH'), findsOneWidget);
    await tester.tap(find.text('Warnings'));
    await tester.pumpAndSettle();
    expect(find.text('No matching alerts'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Resolved'));
    await tester.pumpAndSettle();
    expect(find.text('Alert A'), findsNothing);
    await tester.tap(find.text('Alert B'));
    await tester.pumpAndSettle();
    expect(find.text('Incident ID: B'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Incident ID: B'), findsNothing);
  });
}
