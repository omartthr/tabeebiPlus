import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabeebi_flutter/core/localization/app_localizations.dart';
import 'package:tabeebi_flutter/core/network/tabeebi_api_client.dart';
import 'package:tabeebi_flutter/data/models/tabeebi_models.dart';
import 'package:tabeebi_flutter/data/repositories/tabeebi_repository.dart';
import 'package:tabeebi_flutter/features/appointments/appointments_screen.dart';

class _FakeRescheduleRepo extends TabeebiRepository {
  _FakeRescheduleRepo(this.items) : super(TabeebiApiClient());

  final List<Appointment> items;

  @override
  Future<List<Appointment>> getMyAppointments() async => items;

  @override
  Future<Doctor?> getDoctor(String id) async => Doctor(
    id: id,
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
  );
}

void main() {
  tearDown(() {
    AppLocalizations.currentLanguage = 'en';
  });

  testWidgets('Pending appointment allows reschedule instead of cancel modal', (
    tester,
  ) async {
    AppLocalizations.currentLanguage = 'tr';
    Appointment? rescheduled;
    Doctor? rescheduledDoctor;

    final repo = _FakeRescheduleRepo(const [
      Appointment(
        id: 'appt-pending',
        doctorId: 'doc-1',
        doctor: 'Dr. efekan celik',
        specialty: 'Genel Diş Hekimliği',
        date: '2026-12-09',
        time: '09:10',
        status: 'pending',
        initials: 'DEC',
        hue: 175,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: Scaffold(
          body: AppointmentsScreen(
            repository: repo,
            onBookAgain: (_) {},
            onResults: () {},
            onReschedule: (appt, doc) {
              rescheduled = appt;
              rescheduledDoctor = doc;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Yeniden planla'));
    await tester.pumpAndSettle();

    expect(find.text('Randevuyu İptal Et'), findsNothing);
    expect(rescheduled?.id, 'appt-pending');
    expect(rescheduledDoctor?.id, 'doc-1');
  });

  testWidgets('Confirmed appointment blocks reschedule with warning dialog', (
    tester,
  ) async {
    AppLocalizations.currentLanguage = 'tr';
    var rescheduleCalled = false;

    final repo = _FakeRescheduleRepo(const [
      Appointment(
        id: 'appt-confirmed',
        doctorId: 'doc-1',
        doctor: 'Dr. efekan celik',
        specialty: 'Genel Diş Hekimliği',
        date: '2026-12-09',
        time: '09:10',
        status: 'confirmed',
        initials: 'DEC',
        hue: 175,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        home: Scaffold(
          body: AppointmentsScreen(
            repository: repo,
            onBookAgain: (_) {},
            onResults: () {},
            onReschedule: (_, _) => rescheduleCalled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Yeniden planla'));
    await tester.pumpAndSettle();

    expect(rescheduleCalled, isFalse);
    expect(find.text('Değişiklik Yapılamaz'), findsOneWidget);
    expect(find.text('Randevuyu İptal Et'), findsNothing);
  });
}
