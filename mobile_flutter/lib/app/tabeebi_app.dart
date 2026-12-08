import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/app_colors.dart';
import '../core/auth/auth_session_store.dart';
import '../core/localization/app_localizations.dart';
import '../core/network/tabeebi_api_client.dart';
import '../data/models/tabeebi_models.dart';
import '../data/repositories/demo_data.dart';
import '../data/repositories/tabeebi_repository.dart';
import '../features/ai/ai_chat_screen.dart';
import '../features/appointments/appointments_screen.dart';
import '../features/appointments/booking_screen.dart';
import '../features/appointments/confirmed_screen.dart';
import '../features/auth/complete_profile_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/doctors/doctor_detail_screen.dart';
import '../features/doctors/doctor_list_screen.dart';
import '../features/home/home_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/privacy_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/results/results_screen.dart';
import '../features/support/help_screen.dart';
import 'app_route.dart';
import 'main_shell.dart';

class TabeebiApp extends StatefulWidget {
  const TabeebiApp({super.key});

  @override
  State<TabeebiApp> createState() => _TabeebiAppState();
}

class _TabeebiAppState extends State<TabeebiApp> {
  String _locale = 'en';

  void _changeLocale(String lang) {
    setState(() {
      _locale = lang;
      AppLocalizations.currentLanguage = lang;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tabeebi',
      locale: Locale(_locale),
      supportedLocales: const [
        Locale('en'),
        Locale('tr'),
        Locale('ar'),
        Locale('ku'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.teal700),
        fontFamily: 'Roboto',
      ),
      home: TabeebiRoot(
        currentLanguage: _locale,
        onLanguageChanged: _changeLocale,
      ),
    );
  }
}

class TabeebiRoot extends StatefulWidget {
  const TabeebiRoot({
    super.key,
    required this.currentLanguage,
    required this.onLanguageChanged,
  });

  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;

  @override
  State<TabeebiRoot> createState() => _TabeebiRootState();
}

class _TabeebiRootState extends State<TabeebiRoot> {
  RootFlow flow = RootFlow.welcome;
  bool _authBackwards = false;
  MainTab tab = MainTab.home;
  StackScreen stack = StackScreen.main;
  final List<StackScreen> _screenHistory = [];
  final _helpKey = GlobalKey<HelpScreenState>();
  UserData? user;
  Specialty? selectedSpecialty;
  Doctor? selectedDoctor;
  Appointment? rescheduleAppointment;
  BookingDraft? confirmedBooking;
  String? pendingName;
  String? pendingPhone;
  bool pendingIsLogin = false;
  String? authToken;
  bool restoringSession = true;

  final AuthSessionStore _sessionStore = AuthSessionStore();
  late final TabeebiApiClient api = TabeebiApiClient(
    tokenProvider: () async => authToken,
  );
  late final TabeebiRepository repository = TabeebiRepository(api);

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    AuthSession? session;
    try {
      session = await _sessionStore.load();
    } catch (_) {
      session = null;
    }
    if (!mounted) return;
    setState(() {
      user = session?.user;
      authToken = session?.token;
      flow = session == null ? RootFlow.welcome : RootFlow.main;
      restoringSession = false;
    });
  }

  Future<void> _saveSession(UserData verifiedUser, String token) async {
    await _sessionStore.save(verifiedUser, token);
  }

  Future<void> _clearSession() async {
    await _sessionStore.clear();
    if (!mounted) return;
    setState(() {
      user = null;
      authToken = null;
      flow = RootFlow.welcome;
      stack = StackScreen.main;
      _screenHistory.clear();
      tab = MainTab.home;
    });
  }

  void _goMain({MainTab? nextTab}) {
    setState(() {
      flow = RootFlow.main;
      stack = StackScreen.main;
      rescheduleAppointment = null;
      _screenHistory.clear();
      if (nextTab != null) tab = nextTab;
    });
  }

  void _openStack(
    StackScreen next, {
    Specialty? specialty,
    Doctor? doctor,
    Appointment? reschedule,
    BookingDraft? booking,
  }) {
    setState(() {
      if (next != stack) _screenHistory.add(stack);
      stack = next;
      selectedSpecialty = specialty ?? selectedSpecialty;
      selectedDoctor = doctor ?? selectedDoctor;
      rescheduleAppointment = next == StackScreen.booking ? reschedule : null;
      confirmedBooking = booking ?? confirmedBooking;
    });
  }

  bool get _canExit =>
      !restoringSession &&
      (flow == RootFlow.welcome ||
          (flow == RootFlow.main &&
              stack == StackScreen.main &&
              tab == MainTab.home));

  void _handleBack() {
    if (restoringSession) return;
    if (flow != RootFlow.main) {
      setState(() {
        _authBackwards = true;
        flow = flow == RootFlow.otp
            ? (pendingIsLogin ? RootFlow.login : RootFlow.register)
            : RootFlow.welcome;
      });
      return;
    }
    if (stack == StackScreen.help &&
        (_helpKey.currentState?.closeForm() ?? false)) {
      return;
    }
    if (stack == StackScreen.confirmed) {
      _goMain(nextTab: MainTab.appointments);
      return;
    }
    setState(() {
      if (stack != StackScreen.main) {
        stack = _screenHistory.isEmpty
            ? StackScreen.main
            : _screenHistory.removeLast();
      } else {
        tab = MainTab.home;
      }
    });
  }

  Widget _buildScreen() {
    if (flow == RootFlow.welcome) {
      return WelcomeScreen(
        currentLanguage: widget.currentLanguage,
        onLanguageChanged: widget.onLanguageChanged,
        onLogin: () => setState(() {
          _authBackwards = false;
          flow = RootFlow.login;
        }),
        onRegister: () => setState(() {
          _authBackwards = false;
          flow = RootFlow.register;
        }),
      );
    }
    if (flow == RootFlow.login) {
      return LoginScreen(
        onBack: _handleBack,
        api: api,
        onOtp: (phone) => setState(() {
          _authBackwards = false;
          pendingPhone = phone;
          pendingName = null;
          pendingIsLogin = true;
          flow = RootFlow.otp;
        }),
        onRegister: () => setState(() {
          _authBackwards = false;
          flow = RootFlow.register;
        }),
      );
    }
    if (flow == RootFlow.register) {
      return RegisterScreen(
        onBack: _handleBack,
        api: api,
        onOtp: (name, phone) => setState(() {
          _authBackwards = false;
          pendingName = name;
          pendingPhone = phone;
          pendingIsLogin = false;
          flow = RootFlow.otp;
        }),
        onLogin: () => setState(() {
          _authBackwards = true;
          flow = RootFlow.login;
        }),
      );
    }
    if (flow == RootFlow.otp) {
      return OtpScreen(
        onBack: _handleBack,
        api: api,
        name: pendingName,
        phone: pendingPhone ?? '',
        isLogin: pendingIsLogin,
        onVerified: (verifiedUser, token) async {
          authToken = token;
          user = verifiedUser;
          if (!pendingIsLogin || verifiedUser.needsProfile) {
            setState(() {
              _authBackwards = false;
              flow = RootFlow.completeProfile;
            });
            return;
          }
          await _saveSession(verifiedUser, token);
          _goMain();
        },
      );
    }
    if (flow == RootFlow.completeProfile) {
      return CompleteProfileScreen(
        api: api,
        user: user ?? UserData(phone: pendingPhone ?? '', token: authToken),
        onBack: _clearSession,
        onCompleted: (completedUser) async {
          final token = authToken ?? completedUser.token ?? '';
          user = completedUser;
          if (token.isNotEmpty) {
            await _saveSession(completedUser, token);
          }
          _goMain();
        },
      );
    }

    return switch (stack) {
      StackScreen.main => MainShell(
        selectedTab: tab,
        onTabChanged: (next) => setState(() => tab = next),
        home: HomeScreen(
          repository: repository,
          userName: user?.name ?? AppLocalizations.t('user_default'),
          onNotifications: () => _openStack(StackScreen.notifications),
          onSpecialty: (specialty) =>
              _openStack(StackScreen.doctorList, specialty: specialty),
          onAi: () => setState(() => tab = MainTab.ai),
        ),
        appointments: AppointmentsScreen(
          repository: repository,
          onBookAgain: (doctor) =>
              _openStack(StackScreen.booking, doctor: doctor),
          onReschedule: (appointment, doctor) => _openStack(
            StackScreen.booking,
            doctor: doctor,
            reschedule: appointment,
          ),
          onResults: () => setState(() => tab = MainTab.results),
        ),
        ai: AiChatScreen(),
        results: ResultsScreen(repository: repository),
        profile: ProfileScreen(
          user: user,
          repository: repository,
          currentLanguage: widget.currentLanguage,
          onLanguageChanged: widget.onLanguageChanged,
          onNavigateToTab: (nextTab) => setState(() => tab = nextTab),
          onHelp: () => _openStack(StackScreen.help),
          onPrivacy: () => _openStack(StackScreen.privacy),
          onSignOut: _clearSession,
        ),
      ),
      StackScreen.notifications => NotificationsScreen(
        repository: repository,
        onBack: _handleBack,
      ),
      StackScreen.doctorList => DoctorListScreen(
        specialty: selectedSpecialty ?? specialties.first,
        repository: repository,
        onBack: _handleBack,
        onDoctor: (doctor) =>
            _openStack(StackScreen.doctorDetail, doctor: doctor),
      ),
      StackScreen.doctorDetail => DoctorDetailScreen(
        doctor: selectedDoctor ?? doctors.first,
        repository: repository,
        onBack: _handleBack,
        onBook: (doctor) => _openStack(StackScreen.booking, doctor: doctor),
      ),
      StackScreen.booking => BookingScreen(
        doctor: selectedDoctor ?? doctors.first,
        repository: repository,
        patientId: user?.id,
        rescheduleAppointment: rescheduleAppointment,
        onBack: _handleBack,
        onConfirmed: (booking) =>
            _openStack(StackScreen.confirmed, booking: booking),
        onRescheduled: () => _goMain(nextTab: MainTab.appointments),
      ),
      StackScreen.confirmed => ConfirmedScreen(
        booking:
            confirmedBooking ??
            BookingDraft(
              doctor: selectedDoctor ?? doctors.first,
              day: 'Today',
              time: '10:30 AM',
              payment: 'Cash',
            ),
        onDone: (nextTab) => _goMain(nextTab: nextTab),
      ),
      StackScreen.help => HelpScreen(
        key: _helpKey,
        repository: repository,
        onBack: _handleBack,
      ),
      StackScreen.privacy => PrivacyScreen(
        onBack: _handleBack,
        onDeleteAccount: _clearSession,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (restoringSession) {
      return const PopScope<Object?>(
        canPop: false,
        child: Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppColors.teal700),
          ),
        ),
      );
    }

    return PopScope<Object?>(
      canPop: _canExit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: AnimatedSwitcher(
        duration: flow == RootFlow.main
            ? const Duration(milliseconds: 280)
            : const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          if (flow != RootFlow.main) {
            return AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (context, child) =>
                  animation.status == AnimationStatus.reverse
                  ? child!
                  : FractionalTranslation(
                      translation: Offset(
                        (_authBackwards ? -1 : 1) *
                            (1 -
                                Curves.easeOutCubic.transform(animation.value)),
                        0,
                      ),
                      child: child,
                    ),
            );
          }
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey('${flow.name}_${stack.name}'),
          child: _buildScreen(),
        ),
      ),
    );
  }
}
