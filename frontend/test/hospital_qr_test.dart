import 'dart:async';

import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/screens/elderly/hospital_qr_code_screen.dart';

void main() {
  testWidgets('QR hides while loading and retries after a failed refresh', (tester) async {
    final calls = <bool>[];
    final requests = <Completer<String?>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HospitalQrPanel(
            load: ({required bool refresh}) {
              calls.add(refresh);
              final pending = Completer<String?>();
              requests.add(pending);
              return pending.future;
            },
          ),
        ),
      ),
    );
    expect(find.byType(QrImageView), findsNothing);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
    requests.first.complete('https://example.org/qr/old');
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    await tester.tap(find.text('Refresh QR Code'));
    await tester.pump();
    expect(find.byType(QrImageView), findsNothing);
    requests.last.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
    await tester.tap(find.text('Try again'));
    requests.last.complete('https://example.org/qr/new');
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(calls, [false, true, true]);
  });
}
