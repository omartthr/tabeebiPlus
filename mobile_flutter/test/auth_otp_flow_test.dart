import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/core/network/tabeebi_api_client.dart';
import 'package:tabeebi_flutter/data/models/tabeebi_models.dart';
import 'package:tabeebi_flutter/features/auth/complete_profile_screen.dart';
import 'package:tabeebi_flutter/features/auth/login_screen.dart';
import 'package:tabeebi_flutter/features/auth/otp_screen.dart';
import 'package:tabeebi_flutter/features/auth/register_screen.dart';

class _MockAuthApi extends TabeebiApiClient {
  _MockAuthApi({
    this.existingPatient = false,
    this.failSendOtp = false,
    this.validCode = '4821',
  }) : super(baseUrl: 'http://localhost');

  final bool existingPatient;
  final bool failSendOtp;
  final String validCode;
  int sendOtpCalls = 0;

  @override
  Future<ApiResult<dynamic>> getPatient(String phone) async {
    if (existingPatient) {
      return ApiResult(
        data: {'id': 'p1', 'phone': '964$phone', 'name': 'Test Patient'},
        statusCode: 200,
      );
    }
    return const ApiResult(
      error: 'Account not found. Please register first.',
      statusCode: 404,
    );
  }

  @override
  Future<ApiResult<dynamic>> sendOtp(String phone) async {
    sendOtpCalls++;
    if (failSendOtp) {
      return const ApiResult(
        error: 'WhatsApp code could not be sent. Please try again.',
        statusCode: 502,
      );
    }
    return const ApiResult(data: {'message': 'sent'}, statusCode: 200);
  }

  @override
  Future<ApiResult<dynamic>> verifyOtp(String phone, String code) async {
    if (code == validCode) {
      return ApiResult(
        data: {
          'token': 'real-sanctum-token',
          'patient': {
            'id': 'p1',
            'phone': '964$phone',
            'name': 'User 4567',
            'is_registered': true,
          },
        },
        statusCode: 200,
      );
    }
    return const ApiResult(
      error: 'Invalid verification code.',
      statusCode: 400,
    );
  }

  @override
  Future<ApiResult<dynamic>> updatePatientProfile({
    required String firstName,
    required String lastName,
    required int age,
  }) async {
    return ApiResult(
      data: {
        'patient': {
          'id': 'p1',
          'phone': '9647501234567',
          'first_name': firstName,
          'last_name': lastName,
          'name': '$firstName $lastName',
          'age': age,
          'is_registered': true,
        },
      },
      statusCode: 200,
    );
  }
}

void main() {
  testWidgets('LoginScreen blocks unregistered phone with dialog', (
    tester,
  ) async {
    String? otpPhone;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          api: _MockAuthApi(existingPatient: false),
          onBack: () {},
          onOtp: (p) => otpPhone = p,
          onRegister: () {},
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '7501234567');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(otpPhone, isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('RegisterScreen blocks already-registered phone with dialog', (
    tester,
  ) async {
    String? otpPhone;
    await tester.pumpWidget(
      MaterialApp(
        home: RegisterScreen(
          api: _MockAuthApi(existingPatient: true),
          onBack: () {},
          onOtp: (_, p) => otpPhone = p,
          onLogin: () {},
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '7501234567');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(otpPhone, isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('OtpScreen allows immediate resend on Twilio error and verifies valid code', (
    tester,
  ) async {
    final failingApi = _MockAuthApi(failSendOtp: true);
    await tester.pumpWidget(
      MaterialApp(
        home: OtpScreen(
          api: failingApi,
          phone: '7501234567',
          onBack: () {},
          onVerified: (_, _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(failingApi.sendOtpCalls, 1);
    expect(find.byKey(const ValueKey('otp-resend')), findsOneWidget);

    UserData? verifiedUser;
    String? verifiedToken;
    final okApi = _MockAuthApi(validCode: '4821');
    await tester.pumpWidget(
      MaterialApp(
        home: OtpScreen(
          api: okApi,
          phone: '7501234567',
          onBack: () {},
          onVerified: (u, t) {
            verifiedUser = u;
            verifiedToken = t;
          },
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), '4821');
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pump(const Duration(milliseconds: 400));

    expect(verifiedToken, 'real-sanctum-token');
    expect(verifiedUser?.isRegistered, isTrue);
  });

  testWidgets('CompleteProfileScreen saves first name, last name, and calendar birth date age', (
    tester,
  ) async {
    UserData? completed;
    await tester.pumpWidget(
      MaterialApp(
        home: CompleteProfileScreen(
          api: _MockAuthApi(),
          user: const UserData(phone: '9647501234567', token: 'tok'),
          onCompleted: (u) => completed = u,
        ),
      ),
    );

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), 'Efekan');
    await tester.enterText(fields.at(1), 'Celik');
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('birth-date-field')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('cal-confirm-btn')));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(completed?.firstName, 'Efekan');
    expect(completed?.lastName, 'Celik');
    expect(completed?.name, 'Efekan Celik');
    expect(completed?.age, isNotNull);
    expect(completed!.age!, greaterThanOrEqualTo(1));
  });
}
