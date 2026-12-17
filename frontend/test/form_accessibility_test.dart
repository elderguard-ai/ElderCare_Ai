import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/widgets/common/clinical_button.dart';
import 'package:elder_guard_app/widgets/common/clinical_text_field.dart';
import 'package:elder_guard_app/widgets/common/step_progress_bar.dart';

void main() {
  testWidgets('step indicator has one descriptive announcement', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: StepProgressBar(currentStep: 2))));
    expect(find.bySemanticsLabel('Step 2 of 3, Health'), findsOneWidget);
  });

  testWidgets('password input carries a label without suggestions', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ClinicalTextField(label: 'Password', hintText: 'Required', obscureText: true),
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enableSuggestions, isFalse);
    expect(field.autocorrect, isFalse);
    expect(find.bySemanticsLabel(RegExp('Password')), findsOneWidget);
  });

  testWidgets('disabled actions do not respond and long labels fit', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 210, child: ClinicalButton(text: 'Complete registration and pair device')),
        ),
      ),
    );
    final ink = tester.widget<InkWell>(find.byType(InkWell));
    expect(ink.onTap, isNull);
    expect(ink.onTapDown, isNull);
    expect(tester.takeException(), isNull);
  });
}
