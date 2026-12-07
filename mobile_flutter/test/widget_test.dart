import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/app/tabeebi_app.dart';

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
}
