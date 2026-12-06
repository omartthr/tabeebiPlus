import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/app/app_route.dart';
import 'package:tabeebi_flutter/app/main_shell.dart';
import 'package:tabeebi_flutter/features/ai/ai_chat_screen.dart';

void main() {
  for (final bottomSafeArea in [0.0, 24.0]) {
    testWidgets(
      'AI composer avoids navigation and keyboard with inset $bottomSafeArea',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        double keyboard = 0;
        late StateSetter update;
        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return MediaQuery(
                  data: MediaQueryData(
                    size: const Size(360, 800),
                    viewPadding: EdgeInsets.only(bottom: bottomSafeArea),
                    padding: EdgeInsets.only(
                      bottom: keyboard == 0 ? bottomSafeArea : 0,
                    ),
                    viewInsets: EdgeInsets.only(bottom: keyboard),
                  ),
                  child: MainShell(
                    selectedTab: MainTab.ai,
                    onTabChanged: (_) {},
                    home: const SizedBox(),
                    appointments: const SizedBox(),
                    ai: const AiChatScreen(),
                    results: const SizedBox(),
                    profile: const SizedBox(),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.byType(TextField);
        final navigation = find.text('Bookings');
        expect(
          tester.getRect(field).bottom + 20,
          lessThan(tester.getRect(navigation).top),
        );
        await tester.enterText(field, 'A question\nwith multiple lines');
        await tester.pumpAndSettle();
        expect(
          tester.getRect(field).bottom + 20,
          lessThan(tester.getRect(navigation).top),
        );
        update(() => keyboard = 300);
        await tester.pumpAndSettle();
        expect(navigation, findsNothing);
        expect(tester.getRect(field).bottom, lessThanOrEqualTo(500));
        expect(tester.getRect(field).bottom, greaterThan(450));
        expect(
          tester.getRect(find.byIcon(Icons.send_rounded)).bottom,
          lessThanOrEqualTo(500),
        );
        update(() => keyboard = 0);
        await tester.pumpAndSettle();
        expect(navigation, findsOneWidget);
        expect(
          tester.widget<TextField>(field).controller!.text,
          contains('multiple lines'),
        );
        expect(
          tester.getRect(field).bottom + 20,
          lessThan(tester.getRect(navigation).top),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
