import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/app/tabeebi_app.dart';
import 'package:tabeebi_flutter/features/auth/login_screen.dart';
import 'package:tabeebi_flutter/features/auth/register_screen.dart';
import 'package:tabeebi_flutter/features/auth/welcome_screen.dart';
import 'package:tabeebi_flutter/core/localization/app_localizations.dart';

void main() {
  testWidgets('Tabeebi Flutter app starts at welcome screen', (tester) async {
    await tester.pumpWidget(const TabeebiApp());
    await tester.pumpAndSettle();

    expect(find.text('Your trusted\ndoctor, one tap away.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('language picker opens beside its pill and changes language', (
    tester,
  ) async {
    await tester.pumpWidget(const TabeebiApp());
    await tester.pumpAndSettle();

    final pill = find.text('EN');
    final pillBottom = tester.getBottomLeft(pill).dy;
    await tester.tap(pill);
    await tester.pumpAndSettle();

    expect(find.text('Select language'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Select language')).dy,
      greaterThan(pillBottom),
    );
    await tester.tap(find.text('Türkçe'));
    await tester.pumpAndSettle();
    expect(find.text('TR'), findsOneWidget);
    expect(find.text('Select language'), findsNothing);
  });

  testWidgets('welcome actions open auth screens after press feedback', (
    tester,
  ) async {
    AppLocalizations.currentLanguage = 'en';
    await tester.pumpWidget(const TabeebiApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get started'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('I already have an account'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '7501234567');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
      isNotNull,
    );
  });
}
