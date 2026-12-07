import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/app/app_route.dart';
import 'package:tabeebi_flutter/app/main_shell.dart';
import 'package:tabeebi_flutter/app/tabeebi_app.dart';
import 'package:tabeebi_flutter/features/auth/welcome_screen.dart';

void main() {
  const sessionChannel = MethodChannel('tabeebi/session_store');
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> startInProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      sessionChannel,
      (call) async => call.method == 'getString'
          ? jsonEncode({
              'token': 'test-token',
              'saved_at': DateTime.now().toIso8601String(),
              'user': {'id': 'test', 'name': 'Test User', 'phone': '123'},
            })
          : null,
    );
    await tester.pumpWidget(const TabeebiApp());
    await tester.pumpAndSettle();
    tester
        .widget<MainShell>(find.byType(MainShell))
        .onTabChanged(MainTab.profile);
    await tester.pumpAndSettle();
  }

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      sessionChannel,
      null,
    );
  });

  testWidgets('profile edit name dialog closes cleanly with open keyboard', (
    tester,
  ) async {
    await startInProfile(tester);

    await tester.tap(find.text('TU'));
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'New Name');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();

    expect(find.text('New Name'), findsOneWidget);

    await tester.tap(find.text('NN'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();

    expect(find.text('New Name'), findsOneWidget);
  });

  testWidgets('profile sign out dialog shows localized prompt and logs out', (
    tester,
  ) async {
    await startInProfile(tester);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Are you sure you want to sign out?'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}
