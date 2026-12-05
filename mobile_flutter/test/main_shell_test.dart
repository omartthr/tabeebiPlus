import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/app/app_route.dart';
import 'package:tabeebi_flutter/app/main_shell.dart';

class _CounterPage extends StatefulWidget {
  const _CounterPage(this.name, this.onInit);
  final String name;
  final VoidCallback onInit;
  @override
  State<_CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<_CounterPage> {
  int count = 0;
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: () => setState(() => count++),
      child: Text('${widget.name}: $count'),
    ),
  );
}

void main() {
  testWidgets('tabs initialize lazily and retain state while inactive', (tester) async {
    int homeStarts = 0;
    int bookingStarts = 0;
    MainTab selected = MainTab.home;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, setState) {
        update = setState;
        return MainShell(
          selectedTab: selected,
          onTabChanged: (tab) => setState(() => selected = tab),
          home: _CounterPage('home', () => homeStarts++),
          appointments: _CounterPage('bookings', () => bookingStarts++),
          ai: const SizedBox(), results: const SizedBox(), profile: const SizedBox(),
        );
      },
    )));
    await tester.pumpAndSettle();
    expect(homeStarts, 1);
    expect(bookingStarts, 0);
    await tester.tap(find.text('home: 0'));
    await tester.pump();
    update(() => selected = MainTab.appointments);
    await tester.pumpAndSettle();
    expect(bookingStarts, 1);
    final hiddenHome = find.text('home: 1', skipOffstage: false);
    expect(TickerMode.valuesOf(tester.element(hiddenHome)).enabled, isFalse);
    update(() => selected = MainTab.home);
    await tester.pumpAndSettle();
    expect(find.text('home: 1'), findsOneWidget);
    expect(homeStarts, 1);
    expect(TickerMode.valuesOf(tester.element(find.text('home: 1'))).enabled, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
