import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/core/network/tabeebi_api_client.dart';
import 'package:tabeebi_flutter/features/auth/otp_screen.dart';

class _FakeOtpApi extends TabeebiApiClient {
  _FakeOtpApi() : super(baseUrl: 'http://localhost');
  int verificationCount = 0;

  @override
  Future<ApiResult<dynamic>> sendOtp(String phone) async =>
      const ApiResult(data: {});

  @override
  Future<ApiResult<dynamic>> verifyOtp(String phone, String code) async {
    verificationCount++;
    return const ApiResult(error: 'invalid code');
  }
}

void main() {
  testWidgets('OTP uses one field for typing, paste, and deletion', (
    tester,
  ) async {
    final api = _FakeOtpApi();
    await tester.pumpWidget(
      MaterialApp(
        home: OtpScreen(
          api: api,
          phone: '7501234567',
          onBack: () {},
          onVerified: (_, _) {},
        ),
      ),
    );
    await tester.pump();

    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    await tester.tap(field);
    await tester.enterText(field, '1234');
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '1234');
    expect(find.text('1'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    await tester.enterText(field, '12');
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '12');
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);

    await tester.pump(const Duration(milliseconds: 200));
    expect(api.verificationCount, 0);
  });
}
