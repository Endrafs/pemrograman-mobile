import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myparwis/shared/widgets/floating_nav_bar.dart';

void main() {
  testWidgets('floating nav renders all items and reports selection', (
    tester,
  ) async {
    var selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: FloatingNavBar(
                selectedIndex: selected,
                onSelected: (index) => setState(() => selected = index),
                items: const [
                  FloatingNavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Beranda',
                  ),
                  FloatingNavItem(
                    icon: Icons.directions_bus_outlined,
                    activeIcon: Icons.directions_bus_filled_rounded,
                    label: 'Armada',
                  ),
                  FloatingNavItem(
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    label: 'Pesanan',
                  ),
                  FloatingNavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profil',
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    for (final label in ['Beranda', 'Armada', 'Pesanan', 'Profil']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();

    expect(selected, 2);
    expect(tester.takeException(), isNull);
  });
}
