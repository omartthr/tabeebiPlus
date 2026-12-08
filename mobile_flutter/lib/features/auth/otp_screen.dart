import 'dart:async';

import 'package:flutter/material.dart';
import '../../shared/widgets/liquid_glass_surface.dart';

import 'package:flutter/services.dart';

import '../../core/network/tabeebi_api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/utils/error_handler.dart';
import '../../data/models/tabeebi_models.dart';
import '../../shared/widgets/top_bar.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.onBack,
    required this.api,
    required this.phone,
    required this.onVerified,
    this.name,
    this.isLogin = false,
  });

  final VoidCallback onBack;
  final TabeebiApiClient api;
  final String phone;
  final String? name;
  final bool isLogin;
  final void Function(UserData user, String token) onVerified;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final code = TextEditingController();
  final codeFocus = FocusNode();
  final seconds = ValueNotifier<int>(60);
  final _otpVersion = ValueNotifier<int>(0);
  bool submitting = false;
  bool sending = false;
  bool registeredForOtp = false;
  bool verified = false;
  int errorTick = 0;
  String? errorMessage;
  Timer? _countdown;
  Timer? _verifyDelay;

  String get cleanPhone => widget.phone
      .replaceAll(RegExp(r'\D'), '')
      .replaceFirst(RegExp(r'^0'), '');
  String get full => code.text;
  bool get valid => full.length == 4;

  @override
  void initState() {
    super.initState();
    codeFocus.addListener(_refreshOtpState);
    _sendOtp();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _verifyDelay?.cancel();
    seconds.dispose();
    _otpVersion.dispose();
    codeFocus.removeListener(_refreshOtpState);
    codeFocus.dispose();
    code.dispose();
    super.dispose();
  }

  void _refreshOtpState() {
    _otpVersion.value++;
  }

  void _tick() {
    _countdown?.cancel();
    _countdown = Timer(const Duration(seconds: 1), () {
      if (!mounted || seconds.value <= 0) return;
      seconds.value--;
      _tick();
    });
  }

  Future<void> _sendOtp() async {
    setState(() => sending = true);
    final result = await _requestOtp();
    if (!mounted) return;
    setState(() => sending = false);
    if (result.error != null) {
      _countdown?.cancel();
      seconds.value = 0;
      ErrorHandler.showError(
        context,
        result.error ?? 'WhatsApp code could not be sent. Try again.',
      );
      return;
    }
    seconds.value = 60;
    _tick();
  }

  Future<ApiResult<dynamic>> _requestOtp() async {
    if (widget.isLogin) {
      return widget.api.login(cleanPhone);
    }
    final name = widget.name?.trim();
    if (name != null && name.isNotEmpty && !registeredForOtp) {
      final result = await widget.api.register(cleanPhone, name);
      if (result.error == null) {
        registeredForOtp = true;
      }
      return result;
    }
    return widget.api.sendOtp(cleanPhone);
  }

  Future<void> _resend() async {
    _verifyDelay?.cancel();
    code.clear();
    setState(() {
      errorTick = 0;
      errorMessage = null;
    });
    codeFocus.requestFocus();
    _otpVersion.value++;
    await _sendOtp();
  }

  Future<void> _verify() async {
    if (!valid || submitting) return;
    setState(() => submitting = true);
    final result = await widget.api.verifyOtp(cleanPhone, full);
    if (!mounted) return;

    final data = result.data;
    final token = data is Map ? data['token']?.toString() : null;
    final patient = data is Map ? data['patient'] : null;

    if (result.error != null || token == null || patient is! Map) {
      setState(() {
        submitting = false;
        verified = false;
        errorTick++;
        errorMessage = result.error;
      });
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;
      code.clear();
      codeFocus.requestFocus();
      setState(() => errorTick = 0);
      _otpVersion.value++;
      return;
    }

    final user = UserData(
      id: patient['id']?.toString(),
      phone: patient['phone']?.toString() ?? cleanPhone,
      name: patient['name']?.toString().isNotEmpty == true
          ? patient['name'].toString()
          : widget.name ?? '',
      firstName: patient['first_name']?.toString(),
      lastName: patient['last_name']?.toString(),
      age: int.tryParse(patient['age']?.toString() ?? ''),
      avatarHue: int.tryParse(patient['avatar_hue']?.toString() ?? ''),
      isRegistered:
          patient['is_registered'] == true ||
          patient['is_registered']?.toString() == '1',
      token: token,
    );

    FocusScope.of(context).unfocus();
    setState(() => verified = true);
    await Future<void>.delayed(const Duration(milliseconds: 320));
    if (!mounted) return;
    widget.onVerified(user, token);
  }

  void _setCode(String value) {
    _verifyDelay?.cancel();
    _otpVersion.value++;
    if (value.length == 4) {
      _verifyDelay = Timer(const Duration(milliseconds: 180), _verify);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = bottomInset > 0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              title: AppLocalizations.t('verify_number'),
              onBack: widget.onBack,
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                padding: EdgeInsets.fromLTRB(
                  20,
                  keyboardOpen ? 8 : 16,
                  20,
                  keyboardOpen ? 12 : 20,
                ),
                children: [
                  _VerificationIntroCard(
                    sending: sending,
                    compact: keyboardOpen,
                  ),
                  SizedBox(height: keyboardOpen ? 18 : 30),
                  ValueListenableBuilder<int>(
                    valueListenable: _otpVersion,
                    builder: (context, version, child) => _OtpCodeInput(
                      controller: code,
                      focusNode: codeFocus,
                      verified: verified,
                      readOnly: submitting || errorTick > 0 || verified,
                      error: errorTick > 0,
                      onChanged: _setCode,
                    ),
                  ),
                  SizedBox(height: keyboardOpen ? 14 : 24),
                  ValueListenableBuilder<int>(
                    valueListenable: seconds,
                    builder: (context, remaining, child) => Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: errorTick > 0 && !submitting
                            ? Text(
                                errorMessage ??
                                    'The code is incorrect. Try again.',
                                key: const ValueKey('otp-error'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.red500,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : remaining > 0
                            ? Text.rich(
                                TextSpan(
                                  text:
                                      '${AppLocalizations.t('resend_code_in')} ',
                                  children: [
                                    TextSpan(
                                      text:
                                          '0:${remaining.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: AppColors.ink700,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                key: const ValueKey('otp-timer'),
                                style: const TextStyle(
                                  color: AppColors.ink500,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            : TextButton(
                                key: const ValueKey('otp-resend'),
                                onPressed: sending ? null : _resend,
                                child: Text(AppLocalizations.t('resend_code')),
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
    );
  }
}

class _VerificationIntroCard extends StatelessWidget {
  const _VerificationIntroCard({required this.sending, required this.compact});

  final bool sending;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        compact ? 16 : 22,
        20,
        compact ? 16 : 20,
      ),
      decoration: AppCardStyle.decoration(radius: 26),
      child: Column(
        children: [
          Container(
            width: compact ? 56 : 72,
            height: compact ? 56 : 72,
            decoration: BoxDecoration(
              color: AppColors.teal700.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.teal700.withValues(alpha: 0.18),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: compact ? 36 : 46,
                  height: compact ? 36 : 46,
                  decoration: const BoxDecoration(
                    color: AppColors.teal50,
                    shape: BoxShape.circle,
                  ),
                ),
                const Icon(
                  Icons.mark_chat_unread_outlined,
                  color: AppColors.teal700,
                  size: 25,
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 12 : 18),
          Text(
            AppLocalizations.t('check_messages'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.ink900,
              fontSize: compact ? 21 : 24,
              height: 1.12,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: compact ? 6 : 9),
          const Text(
            'We sent a 4-digit code to your phone.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.ink500,
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: sending
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            color: AppColors.teal700,
                            strokeWidth: 2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${AppLocalizations.t('loading')}...',
                          style: const TextStyle(
                            color: AppColors.teal700,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// One editable field drives four lightweight visual boxes. The keyboard keeps
/// one input connection while typing, deleting, pasting, and autofilling.
class _OtpCodeInput extends StatelessWidget {
  const _OtpCodeInput({
    required this.controller,
    required this.focusNode,
    required this.verified,
    required this.readOnly,
    required this.error,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool verified;
  final bool readOnly;
  final bool error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final value = controller.text;
    final activeIndex = value.length.clamp(0, 3);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: SizedBox(
          height: 78,
          child: Stack(
            children: [
              Positioned.fill(
                child: Row(
                  children: [
                    for (var index = 0; index < 4; index++) ...[
                      if (index > 0) const SizedBox(width: 10),
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: error
                                ? AppColors.red100
                                : verified
                                ? AppColors.teal50
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: error
                                  ? AppColors.red500
                                  : focusNode.hasFocus && index == activeIndex
                                  ? AppColors.teal700
                                  : AppColors.ink200,
                              width: focusNode.hasFocus && index == activeIndex
                                  ? 1.8
                                  : 1.4,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              index < value.length ? value[index] : '',
                              style: const TextStyle(
                                color: AppColors.teal900,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    readOnly: readOnly,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    onTap: () {
                      controller.selection = TextSelection.collapsed(
                        offset: controller.text.length,
                      );
                    },
                    onChanged: onChanged,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      counterText: '',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
