import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/tabeebi_api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_handler.dart';
import '../../data/models/tabeebi_models.dart';
import '../../shared/widgets/liquid_glass_surface.dart';
import '../../shared/widgets/top_bar.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({
    super.key,
    required this.api,
    required this.user,
    required this.onCompleted,
    this.onBack,
  });

  final TabeebiApiClient api;
  final UserData user;
  final ValueChanged<UserData> onCompleted;
  final VoidCallback? onBack;

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  late final TextEditingController firstName = TextEditingController(
    text: widget.user.firstName ?? '',
  );
  late final TextEditingController lastName = TextEditingController(
    text: widget.user.lastName ?? '',
  );
  late final TextEditingController age = TextEditingController(
    text: widget.user.age?.toString() ?? '',
  );

  bool saving = false;

  int? get parsedAge => int.tryParse(age.text.trim());

  bool get valid {
    final a = parsedAge;
    return firstName.text.trim().length >= 2 &&
        lastName.text.trim().length >= 2 &&
        a != null &&
        a >= 1 &&
        a <= 120;
  }

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    age.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final a = parsedAge;
    if (!valid || saving || a == null) return;
    setState(() => saving = true);

    final fName = firstName.text.trim();
    final lName = lastName.text.trim();
    final res = await widget.api.updatePatientProfile(
      firstName: fName,
      lastName: lName,
      age: a,
    );

    if (!mounted) return;
    setState(() => saving = false);

    if (res.error != null) {
      ErrorHandler.showError(context, res.error!);
      return;
    }

    final data = res.data;
    final p = data is Map ? data['patient'] : null;
    final updated = p is Map<String, dynamic>
        ? UserData.fromJson(p).copyWith(token: widget.user.token)
        : widget.user.copyWith(
            firstName: fName,
            lastName: lName,
            name: '$fName $lName',
            age: a,
            isRegistered: true,
          );

    FocusScope.of(context).unfocus();
    widget.onCompleted(updated);
  }

  @override
  Widget build(BuildContext context) {
    final listenable = Listenable.merge([firstName, lastName, age]);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.white,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              TopBar(
                title: AppLocalizations.t('complete_profile_title'),
                onBack: widget.onBack,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                  children: [
                    Text(
                      AppLocalizations.t('lets_know_you'),
                      style: const TextStyle(
                        color: AppColors.ink900,
                        fontSize: 28,
                        height: 1.12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.t('complete_profile_sub'),
                      style: const TextStyle(
                        color: AppColors.ink500,
                        fontSize: 15,
                        height: 1.42,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _Label(AppLocalizations.t('first_name')),
                    const SizedBox(height: 8),
                    _FieldCard(
                      icon: Icons.person_outline_rounded,
                      child: TextField(
                        controller: firstName,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _hintDecoration('Ahmet'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Label(AppLocalizations.t('last_name')),
                    const SizedBox(height: 8),
                    _FieldCard(
                      icon: Icons.badge_outlined,
                      child: TextField(
                        controller: lastName,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _hintDecoration('Yılmaz'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Label(AppLocalizations.t('age_label')),
                    const SizedBox(height: 8),
                    _FieldCard(
                      icon: Icons.cake_outlined,
                      child: TextField(
                        controller: age,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        onSubmitted: (_) => _submit(),
                        decoration: _hintDecoration('28'),
                      ),
                    ),
                    const SizedBox(height: 30),
                    AnimatedBuilder(
                      animation: listenable,
                      builder: (context, _) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: valid
                              ? const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.teal600,
                                    AppColors.teal700,
                                    AppColors.teal800,
                                  ],
                                )
                              : const LinearGradient(
                                  colors: [
                                    Color(0xFFE9EBEB),
                                    Color(0xFFE1E4E4),
                                  ],
                                ),
                          border: Border.all(color: Colors.white, width: 1),
                          boxShadow: valid
                              ? const [
                                  BoxShadow(
                                    color: Color(0x260D4A46),
                                    blurRadius: 14,
                                    offset: Offset(0, 5),
                                  ),
                                ]
                              : AppCardStyle.shadows,
                        ),
                        child: FilledButton(
                          onPressed: valid && !saving ? _submit : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            backgroundColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  AppLocalizations.t('finish_setup'),
                                  style: TextStyle(
                                    color: valid
                                        ? Colors.white
                                        : AppColors.ink400,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: AppColors.ink500,
        fontSize: 11,
        letterSpacing: 0.4,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  const _FieldCard({required this.icon, required this.child});

  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: AppCardStyle.decoration(radius: 16, elevated: false),
      child: Row(
        children: [
          Icon(icon, color: AppColors.teal700, size: 20),
          const SizedBox(width: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}

InputDecoration _hintDecoration(String hint) {
  return const InputDecoration(
    hintStyle: TextStyle(
      color: AppColors.ink400,
      fontSize: 16,
      fontWeight: FontWeight.w500,
    ),
    border: InputBorder.none,
    isDense: true,
  ).copyWith(hintText: hint);
}
