import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/widgets/common/floating_pill_nav.dart';

void main() {
  testWidgets('compact navigation announces every item and routes by index', (tester) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: FloatingPillNavBar(
            currentIndex: 1,
            onTap: (index) => tapped = index,
            items: const [
              FloatingPillNavItem(icon: Icons.home, label: 'Home'),
              FloatingPillNavItem(icon: Icons.person, label: 'Profiles'),
              FloatingPillNavItem(icon: Icons.notifications, label: 'Alerts'),
              FloatingPillNavItem(icon: Icons.menu, label: 'More'),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Profiles')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    await tester.tap(find.byTooltip('Alerts'));
    await tester.pumpAndSettle();
    expect(tapped, 2);
    expect(tester.takeException(), isNull);
  });
}
