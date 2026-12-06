import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/core/network/tabeebi_api_client.dart';
import 'package:tabeebi_flutter/data/models/tabeebi_models.dart';
import 'package:tabeebi_flutter/data/repositories/tabeebi_repository.dart';
import 'package:tabeebi_flutter/features/home/home_screen.dart';

class _Repository extends TabeebiRepository {
  _Repository() : super(TabeebiApiClient());
  @override
  Future<Appointment?> getNextAppointment() async => null;
}

void main() {
  for (final width in [320.0, 360.0, 430.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('AI card layout at $width dp and text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final boundaryKey = GlobalKey();
        int aiTaps = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 850),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: RepaintBoundary(
                  key: boundaryKey,
                  child: HomeScreen(
                    repository: _Repository(),
                    userName: 'Test User',
                    onNotifications: () {},
                    onSpecialty: (_) {},
                    onAi: () => aiTaps++,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('assets/images/ai_card_bg.png'),
            tester.element(find.byType(HomeScreen)),
          ),
        );
        await tester.pumpAndSettle();
        final title = tester.getRect(find.text('AI Health Assistant'));
        final subtitle = tester.getRect(
          find.text('Ask about symptoms, appointments, and next steps.'),
        );
        final buttonFinder = find.widgetWithText(FilledButton, 'Ask AI');
        final button = tester.getRect(buttonFinder);
        final image = tester.getRect(
          find.byKey(const ValueKey('ai-hero-artwork')),
        );
        final sparkle = tester.getRect(
          find.byKey(const ValueKey('ai-hero-sparkle')),
        );
        expect(subtitle.bottom + 8, lessThanOrEqualTo(button.top));
        expect(sparkle.left, closeTo(button.left, 0.1));
        expect(title.left, closeTo(sparkle.right + 6, 0.1));
        expect((sparkle.top - title.top).abs(), lessThanOrEqualTo(2));
        expect(image.contains(button.bottomRight), isTrue);
        expect(image.contains(title.topLeft), isTrue);
        await tester.tap(buttonFinder);
        expect(aiTaps, 1);
        expect(tester.takeException(), isNull);
        if (width == 360 && scale == 1) {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await Directory('build').create(recursive: true);
            await File(
              'build/ai-hero-layout.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
