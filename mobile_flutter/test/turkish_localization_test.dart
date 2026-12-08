import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/core/localization/app_localizations.dart';
import 'package:tabeebi_flutter/core/network/tabeebi_api_client.dart';
import 'package:tabeebi_flutter/core/utils/tabeebi_date_utils.dart';
import 'package:tabeebi_flutter/data/models/tabeebi_models.dart';
import 'package:tabeebi_flutter/data/repositories/demo_data.dart';
import 'package:tabeebi_flutter/data/repositories/tabeebi_repository.dart';
import 'package:tabeebi_flutter/features/ai/ai_chat_screen.dart';
import 'package:tabeebi_flutter/features/appointments/appointments_screen.dart';
import 'package:tabeebi_flutter/features/appointments/booking_screen.dart';
import 'package:tabeebi_flutter/features/doctors/doctor_detail_screen.dart';
import 'package:tabeebi_flutter/features/doctors/doctor_list_screen.dart';
import 'package:tabeebi_flutter/features/home/home_screen.dart';
import 'package:tabeebi_flutter/features/results/results_screen.dart';

class _FakeLocalizationRepo extends TabeebiRepository {
  _FakeLocalizationRepo() : super(TabeebiApiClient());

  @override
  Future<Appointment?> getNextAppointment() async => null;

  @override
  Future<List<Appointment>> getMyAppointments() async => const [
    Appointment(
      id: 'a1',
      doctor: 'Dr. efekan celik',
      specialty: 'Genel Diş Hekimliği',
      date: 'Wed Dec 9',
      time: '09:10',
      status: 'pending',
      initials: 'DEC',
      hue: 175,
      clinic: '35.46081, 44.38241',
    ),
  ];

  @override
  Future<List<Doctor>> getDoctors(Specialty specialty) async => const [
    Doctor(
      id: 'doc-1',
      name: 'Dr. efekan celik',
      specialty: 'Genel Diş Hekimliği',
      rating: 0,
      reviews: 0,
      price: 0,
      today: true,
      exp: '1 yrs',
      loc: '35.46081, 44.38241',
      initials: 'DEC',
      hue: 175,
      locationLat: 35.46081,
      locationLng: 44.38241,
    ),
  ];

  @override
  Future<Map<String, dynamic>?> getDoctorSchedule(String doctorId) async =>
      const {};

  @override
  Future<List<String>> getBookedTimes(String doctorId, String date) async =>
      const [];

  @override
  Future<List<PatientResultItem>> getResults() async => const [];
}

void main() {
  tearDown(() {
    AppLocalizations.currentLanguage = 'en';
  });

  test('formatLocalizedDate translates dates to Turkish', () {
    AppLocalizations.currentLanguage = 'tr';
    expect(formatLocalizedDate('Wed Dec 9'), '9 Ara Çar');
    expect(formatLocalizedDate('2026-12-09'), '9 Ara Çar');
    expect(formatLocalizedDate('Tomorrow'), 'Yarın');
    expect(formatLocalizedDate('Today'), 'Bugün');
    expect(AppLocalizations.statusLabel('pending'), 'Beklemede');
    expect(AppLocalizations.formatExperience('1 yrs'), '1 yıl deneyim');
  });

  testWidgets('AppointmentsScreen renders fully in Turkish', (tester) async {
    AppLocalizations.currentLanguage = 'tr';
    final repo = _FakeLocalizationRepo();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: Scaffold(
          body: AppointmentsScreen(
            repository: repo,
            onBookAgain: (_) {},
            onResults: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Randevularım'), findsOneWidget);
    expect(find.text('Yaklaşan (1)'), findsOneWidget);
    expect(find.text('Geçmiş (0)'), findsOneWidget);
    expect(find.text('Beklemede'), findsOneWidget);
    expect(find.text('9 Ara Çar'), findsOneWidget);
    expect(find.text('Yeniden planla'), findsOneWidget);
    expect(find.text('İptal et'), findsOneWidget);
    expect(find.text('My bookings'), findsNothing);
    expect(find.text('pending'), findsNothing);
  });

  testWidgets('Home, Doctors, Detail, Booking, AI, and Results render in Turkish', (
    tester,
  ) async {
    AppLocalizations.currentLanguage = 'tr';
    final repo = _FakeLocalizationRepo();
    const doc = Doctor(
      id: 'doc-1',
      name: 'Dr. efekan celik',
      specialty: 'Genel Diş Hekimliği',
      rating: 0,
      reviews: 0,
      price: 0,
      today: true,
      exp: '1 yrs',
      loc: '35.46081, 44.38241',
      initials: 'DEC',
      hue: 175,
      locationLat: 35.46081,
      locationLng: 44.38241,
    );

    // HomeScreen
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: Scaffold(
          body: HomeScreen(
            repository: repo,
            userName: 'Omar',
            onNotifications: () {},
            onSpecialty: (_) {},
            onAi: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Uzmanlığa göre ara'), findsOneWidget);
    expect(find.text('Diş Hekimliği'), findsOneWidget);
    expect(find.text('AI Sağlık Asistanı'), findsOneWidget);
    expect(find.text("AI'a Sor"), findsOneWidget);

    // DoctorListScreen
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: DoctorListScreen(
          specialty: specialties.first,
          repository: repo,
          onBack: () {},
          onDoctor: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Diş Hekimliği'), findsOneWidget);
    expect(find.text('Tüm doktorlar'), findsOneWidget);
    expect(find.text('Kerkük\'te 1 doktor müsait'), findsOneWidget);

    // DoctorDetailScreen
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: DoctorDetailScreen(
          doctor: doc,
          repository: repo,
          onBack: () {},
          onBook: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Doktor profili'), findsOneWidget);
    expect(find.text('1 yıl deneyim'), findsOneWidget);
    expect(find.text('ÇALIŞMA SAATLERİ'), findsOneWidget);
    expect(find.text('Pazartesi'), findsOneWidget);
    expect(find.text('Kapalı'), findsWidgets);
    expect(find.text('Randevu al'), findsOneWidget);

    // BookingScreen
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: BookingScreen(
          doctor: doc,
          repository: repo,
          onBack: () {},
          onConfirmed: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Randevu al'), findsOneWidget);
    expect(find.text('Randevuyu onayla'), findsOneWidget);

    // AiChatScreen
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: Scaffold(body: AiChatScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('AI Sağlık Asistanı'), findsOneWidget);
    expect(find.text('Nasıl yardımcı olabilirim?'), findsOneWidget);

    // ResultsScreen
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: Scaffold(body: ResultsScreen(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sonuçlarım'), findsOneWidget);
    expect(find.text('Henüz rapor yok'), findsOneWidget);
  });
}
