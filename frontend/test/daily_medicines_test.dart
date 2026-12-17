import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/models/medication.dart';
import 'package:elder_guard_app/screens/elderly/my_medicines_screen.dart';

void main() {
  MedicationItem dose(String id, {bool taken = false}) => MedicationItem(
    id: id,
    name: 'Dose $id',
    dosage: '1 tablet',
    time: '08:00',
    schedulePeriod: 'Morning',
    instruction: 'With food',
    isTaken: taken,
  );

  testWidgets('filter reflects a confirmed dose and updates today’s count', (tester) async {
    final doses = [dose('A'), dose('B', taken: true)];
    await tester.pumpWidget(
      MaterialApp(
        home: DailyMedicines(
          doses: doses,
          onToggle: (id) async {
            expect(id, 'A');
            doses.first.isTaken = true;
            return true;
          },
        ),
      ),
    );
    expect(find.text('Today: 1 of 2 doses marked taken'), findsOneWidget);
    await tester.tap(find.text('Not taken'));
    await tester.pumpAndSettle();
    expect(find.text('Dose B'), findsNothing);
    await tester.tap(find.text('Mark taken'));
    await tester.pumpAndSettle();
    expect(find.text('No doses match this filter.'), findsOneWidget);
    expect(find.text('Today: 2 of 2 doses marked taken'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Taken'));
    await tester.pumpAndSettle();
    expect(find.text('Dose A'), findsOneWidget);
    expect(find.text('Dose B'), findsOneWidget);
  });

  testWidgets('narrow screens keep the dose action readable with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.7)),
          child: DailyMedicines(doses: [dose('A')], onToggle: (_) async => true),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Mark taken'), findsOneWidget);
  });

  testWidgets('prevent duplicate writes and report a rejected change', (tester) async {
    final pending = Completer<bool>();
    var writes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: DailyMedicines(
          doses: [dose('A')],
          onToggle: (_) {
            writes++;
            return pending.future;
          },
        ),
      ),
    );
    await tester.tap(find.text('Mark taken'));
    await tester.pump();
    await tester.tap(find.text('Saving…'));
    expect(writes, 1);
    pending.complete(false);
    await tester.pumpAndSettle();
    expect(find.textContaining('not saved'), findsOneWidget);
    expect(find.text('Mark taken'), findsOneWidget);
    expect(find.text('Today: 0 of 1 doses marked taken'), findsOneWidget);
  });
}
