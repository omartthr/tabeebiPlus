import 'package:flutter/material.dart';
import '../../shared/widgets/liquid_glass_surface.dart';

import 'package:flutter/services.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/tabeebi_api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_handler.dart';
import '../../shared/widgets/top_bar.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.onBack,
    required this.onOtp,
    required this.onLogin,
    this.api,
  });

  final VoidCallback onBack;
  final void Function(String name, String phone) onOtp;
  final VoidCallback onLogin;
  final TabeebiApiClient? api;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  bool checking = false;

  bool get valid => phone.text.replaceAll(RegExp(r'\D'), '').length >= 10;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                title: AppLocalizations.t('create_account'),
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
                    const SizedBox(height: 12),
                    Text(
                      AppLocalizations.t('register_subtitle'),
                      style: const TextStyle(
                        color: AppColors.ink700,
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _FieldLabel(AppLocalizations.t('phone_number')),
                    const SizedBox(height: 8),
                    _InputWrap(
                      leading: const _PhonePrefix(),
                      child: TextField(
                        controller: phone,
                        keyboardType: TextInputType.phone,
                        decoration: _plainInputDecoration('750 123 4567'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const _PrivacyNotice(),
                    const SizedBox(height: 30),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: phone,
                      builder: (context, value, child) => AnimatedContainer(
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
                          onPressed: valid && !checking ? _continue : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            backgroundColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: checking
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  AppLocalizations.t('continue_btn'),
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
                    const SizedBox(height: 28),
                    _LoginSwitch(onLogin: widget.onLogin),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _continue() async {
    final cleanPhone = phone.text.replaceAll(RegExp(r'\D'), '');
    if (widget.api == null) {
      widget.onOtp('', cleanPhone);
      return;
    }

    setState(() => checking = true);
    final result = await widget.api!.getPatient(cleanPhone);
    if (!mounted) return;
    setState(() => checking = false);

    final isNotFound =
        result.statusCode == 404 || result.error?.contains('HTTP 404') == true;

    if (result.error != null && !isNotFound) {
      ErrorHandler.showError(context, result.error!);
      return;
    }

    if (result.data != null && !isNotFound) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(AppLocalizations.t('login_title')),
          content: const Text(
            'An account with this phone number already exists. Please log in.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppLocalizations.t('ok')),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onLogin();
              },
              child: Text(AppLocalizations.t('login_title')),
            ),
          ],
        ),
      );
      return;
    }

    widget.onOtp('', cleanPhone);
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.ink500,
        fontSize: 11,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _PhonePrefix extends StatelessWidget {
  const _PhonePrefix();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'IQ',
          style: TextStyle(
            color: AppColors.ink700,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(width: 6),
        Text(
          '+964',
          style: TextStyle(
            color: AppColors.ink900,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(width: 10),
        SizedBox(
          height: 22,
          child: VerticalDivider(width: 1, color: AppColors.ink200),
        ),
      ],
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppCardStyle.decoration(radius: 26),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.70),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: AppColors.teal700,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppLocalizations.t('privacy_notice'),
              style: const TextStyle(
                color: AppColors.teal800,
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginSwitch extends StatelessWidget {
  const _LoginSwitch({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        children: [
          TextButton(
            onPressed: onLogin,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 42),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              AppLocalizations.t('btn_login'),
              style: const TextStyle(
                color: AppColors.teal700,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InputWrap extends StatelessWidget {
  const _InputWrap({required this.leading, required this.child});

  final Widget leading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: AppCardStyle.decoration(radius: 16, elevated: false),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

InputDecoration _plainInputDecoration(String hint) {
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
