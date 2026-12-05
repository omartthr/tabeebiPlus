import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/app/app_route.dart';
import 'package:tabeebi_flutter/app/main_shell.dart';
import 'package:tabeebi_flutter/app/tabeebi_app.dart';
import 'package:tabeebi_flutter/data/repositories/demo_data.dart';
import 'package:tabeebi_flutter/features/auth/login_screen.dart';
import 'package:tabeebi_flutter/features/auth/otp_screen.dart';
import 'package:tabeebi_flutter/features/auth/register_screen.dart';
import 'package:tabeebi_flutter/features/auth/welcome_screen.dart';
import 'package:tabeebi_flutter/features/appointments/booking_screen.dart';
import 'package:tabeebi_flutter/features/appointments/appointments_screen.dart';
import 'package:tabeebi_flutter/features/doctors/doctor_detail_screen.dart';
import 'package:tabeebi_flutter/features/doctors/doctor_list_screen.dart';
import 'package:tabeebi_flutter/features/home/home_screen.dart';
import 'package:tabeebi_flutter/features/profile/privacy_screen.dart';
import 'package:tabeebi_flutter/features/profile/profile_screen.dart';
import 'package:tabeebi_flutter/features/support/help_screen.dart';

void main() {
  const sessionChannel = MethodChannel('tabeebi/session_store');
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  int exitRequests = 0;

  Future<void> start(WidgetTester tester, {bool signedIn = true}) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    exitRequests = 0;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exitRequests++;
        return null;
      },
    );
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      sessionChannel,
      (call) async => signedIn && call.method == 'getString'
          ? jsonEncode({
              'token': 'test-token',
              'saved_at': DateTime.now().toIso8601String(),
              'user': {'id': 'test', 'name': 'Test User', 'phone': '123'},
            })
          : null,
    );
    await tester.pumpWidget(const TabeebiApp());
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      sessionChannel,
      null,
    );
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  testWidgets('system back follows doctor and booking history before exiting', (
    tester,
  ) async {
    await start(tester);
    tester
        .widget<HomeScreen>(find.byType(HomeScreen))
        .onSpecialty(specialties.first);
    await tester.pumpAndSettle();
    tester
        .widget<DoctorListScreen>(find.byType(DoctorListScreen))
        .onDoctor(doctors.first);
    await tester.pumpAndSettle();
    tester
        .widget<DoctorDetailScreen>(find.byType(DoctorDetailScreen))
        .onBook(doctors.first);
    await tester.pumpAndSettle();
    expect(find.byType(BookingScreen), findsOneWidget);
    await back(tester);
    expect(find.byType(DoctorDetailScreen), findsOneWidget);
    await back(tester);
    expect(find.byType(DoctorListScreen), findsOneWidget);
    await back(tester);
    expect(find.byType(MainShell), findsOneWidget);
    expect(exitRequests, 0);
    await back(tester);
    expect(exitRequests, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'system back returns to the source tab then home; modal closes first',
    (tester) async {
      await start(tester);
      tester
          .widget<MainShell>(find.byType(MainShell))
          .onTabChanged(MainTab.profile);
      await tester.pumpAndSettle();
      tester.widget<ProfileScreen>(find.byType(ProfileScreen)).onPrivacy();
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyScreen), findsOneWidget);
      await back(tester);
      expect(
        tester.widget<MainShell>(find.byType(MainShell)).selectedTab,
        MainTab.profile,
      );
      final context = tester.element(find.byType(ProfileScreen));
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(title: Text('Test modal')),
      );
      await tester.pumpAndSettle();
      await back(tester);
      expect(find.text('Test modal'), findsNothing);
      expect(
        tester.widget<MainShell>(find.byType(MainShell)).selectedTab,
        MainTab.profile,
      );
      await back(tester);
      expect(
        tester.widget<MainShell>(find.byType(MainShell)).selectedTab,
        MainTab.home,
      );
      expect(exitRequests, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('system back from a direct rebooking returns to bookings', (
    tester,
  ) async {
    await start(tester);
    tester
        .widget<MainShell>(find.byType(MainShell))
        .onTabChanged(MainTab.appointments);
    await tester.pumpAndSettle();
    final shell = tester.widget<MainShell>(find.byType(MainShell));
    // This is the same callback used by the booking-again action.
    final appointments = shell.appointments as AppointmentsScreen;
    appointments.onBookAgain(doctors.first);
    await tester.pumpAndSettle();
    await back(tester);
    expect(find.byType(MainShell), findsOneWidget);
    expect(
      tester.widget<MainShell>(find.byType(MainShell)).selectedTab,
      MainTab.appointments,
    );
    expect(exitRequests, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('system back closes the help form before leaving help', (
    tester,
  ) async {
    await start(tester);
    tester
        .widget<MainShell>(find.byType(MainShell))
        .onTabChanged(MainTab.profile);
    await tester.pumpAndSettle();
    tester.widget<ProfileScreen>(find.byType(ProfileScreen)).onHelp();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contact Us / Submit Complaint'));
    await tester.pumpAndSettle();
    expect(find.text('New complaint'), findsOneWidget);
    await back(tester);
    expect(find.byType(HelpScreen), findsOneWidget);
    expect(find.text('Help center'), findsOneWidget);
    await back(tester);
    expect(
      tester.widget<MainShell>(find.byType(MainShell)).selectedTab,
      MainTab.profile,
    );
    expect(exitRequests, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'system back after confirmation goes to bookings, never back to the form',
    (tester) async {
      await start(tester);
      final shell = tester.widget<MainShell>(find.byType(MainShell));
      (shell.appointments as AppointmentsScreen).onBookAgain(doctors.first);
      await tester.pumpAndSettle();
      tester
          .widget<BookingScreen>(find.byType(BookingScreen))
          .onConfirmed(
            BookingDraft(
              doctor: doctors.first,
              day: 'Today',
              time: '10:00',
              payment: 'Cash',
            ),
          );
      await tester.pumpAndSettle();
      await back(tester);
      expect(
        tester.widget<MainShell>(find.byType(MainShell)).selectedTab,
        MainTab.appointments,
      );
      await back(tester);
      expect(
        tester.widget<MainShell>(find.byType(MainShell)).selectedTab,
        MainTab.home,
      );
      expect(exitRequests, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('system back from OTP returns to the correct auth form', (
    tester,
  ) async {
    await start(tester, signedIn: false);
    tester.widget<WelcomeScreen>(find.byType(WelcomeScreen)).onLogin();
    await tester.pumpAndSettle();
    tester.widget<LoginScreen>(find.byType(LoginScreen)).onOtp('123');
    await tester.pumpAndSettle();
    expect(find.byType(OtpScreen), findsOneWidget);
    await back(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    await back(tester);
    tester.widget<WelcomeScreen>(find.byType(WelcomeScreen)).onRegister();
    await tester.pumpAndSettle();
    tester
        .widget<RegisterScreen>(find.byType(RegisterScreen))
        .onOtp('Test', '123');
    await tester.pumpAndSettle();
    await back(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(exitRequests, 0);
    await tester.pumpWidget(const SizedBox());
  });
}
