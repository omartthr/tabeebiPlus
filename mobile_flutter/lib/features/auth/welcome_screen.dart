import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../shared/widgets/app_logo.dart';
import '../../shared/widgets/dock_glass_surface.dart';

const _welcomeHeroImage = AssetImage('assets/images/welcome_hero.png');

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.currentLanguage,
    required this.onLanguageChanged,
    required this.onLogin,
    required this.onRegister,
  });

  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.teal900,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        backgroundColor: AppColors.teal900,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Image(
              image: _welcomeHeroImage,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.teal900.withValues(alpha: 0.10),
                    AppColors.teal900.withValues(alpha: 0.22),
                    AppColors.teal900.withValues(alpha: 0.28),
                  ],
                  stops: const [0, 0.48, 1],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const AppLogo(
                          variant: AppLogoVariant.dark,
                          width: 142,
                          height: 36,
                        ),
                        _LanguagePill(
                          currentLanguage: currentLanguage,
                          onLanguageChanged: onLanguageChanged,
                        ),
                      ],
                    ),
                    const Spacer(),
                    _WelcomeCopyPanel(onRegister: onRegister, onLogin: onLogin),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguagePill extends StatefulWidget {
  const _LanguagePill({
    required this.currentLanguage,
    required this.onLanguageChanged,
  });

  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;

  @override
  State<_LanguagePill> createState() => _LanguagePillState();
}

class _LanguagePillState extends State<_LanguagePill> {
  bool _pressed = false;
  bool _menuOpen = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showLanguagePicker(context),
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: DockGlassSurface(
          radius: 20,
          active: _pressed || _menuOpen,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Text(
                widget.currentLanguage.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLanguagePicker(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    final screen = MediaQuery.sizeOf(context);
    final menuWidth = (screen.width - 32).clamp(0.0, 300.0);
    final right = (screen.width - anchor.right).clamp(16.0, screen.width);
    final top = anchor.bottom + 8;

    setState(() => _menuOpen = true);
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierLabel: 'Close language picker',
        barrierColor: const Color(0x33000000),
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (routeContext, animation, secondaryAnimation) => Stack(
          children: [
            Positioned(
              top: top,
              right: right,
              width: menuWidth,
              child: AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final growth = Curves.easeOutBack.transform(animation.value);
                  return Transform.scale(
                    alignment: Alignment.topRight,
                    scale: 0.42 + 0.58 * growth,
                    child: Opacity(
                      opacity: (animation.value * 2).clamp(0.0, 1.0),
                      child: child,
                    ),
                  );
                },
                child: DockGlassSurface(
                  radius: 24,
                  magnify: false,
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                          child: Text(
                            AppLocalizations.t('select_language'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        for (final lang in [
                          ('English', 'en', false),
                          ('Türkçe', 'tr', false),
                          ('العربية', 'ar', true),
                          ('کوردی', 'ku', true),
                        ])
                          ListTile(
                            dense: true,
                            title: Text(
                              lang.$1,
                              style: const TextStyle(color: Colors.white),
                            ),
                            trailing: Text(
                              lang.$2.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            subtitle: lang.$3
                                ? Text(
                                    AppLocalizations.t('rtl_layout'),
                                    style: const TextStyle(
                                      color: Color(0xCCFFFFFF),
                                    ),
                                  )
                                : null,
                            onTap: () {
                              Navigator.pop(routeContext);
                              widget.onLanguageChanged(lang.$2);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) setState(() => _menuOpen = false);
  }
}

class _WelcomeCopyPanel extends StatefulWidget {
  const _WelcomeCopyPanel({required this.onRegister, required this.onLogin});

  final VoidCallback onRegister;
  final VoidCallback onLogin;

  @override
  State<_WelcomeCopyPanel> createState() => _WelcomeCopyPanelState();
}

class _WelcomeCopyPanelState extends State<_WelcomeCopyPanel> {
  bool _navigating = false;

  Future<void> _navigate(VoidCallback action) async {
    if (_navigating) return;
    _navigating = true;
    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (mounted) action();
  }

  @override
  Widget build(BuildContext context) {
    return DockGlassSurface(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppLocalizations.t('welcome_title'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              height: 1.08,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            AppLocalizations.t('welcome_subtitle'),
            style: const TextStyle(
              color: Color(0xE6FFFFFF),
              fontSize: 13.5,
              height: 1.42,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          _PressFeedback(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF5BD57),
                    AppColors.amber500,
                    Color(0xFFD9952B),
                  ],
                ),
                border: Border.all(color: const Color(0x99FFFFFF)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x44A46A13),
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: FilledButton(
                onPressed: () => _navigate(widget.onRegister),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: Text(
                  AppLocalizations.t('btn_start'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.teal900,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: _PressFeedback(
              child: TextButton(
                onPressed: () => _navigate(widget.onLogin),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0x12FFFFFF),
                  overlayColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  AppLocalizations.t('btn_login'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Text(
              AppLocalizations.t('terms_agree'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xCCFFFFFF),
                fontSize: 10.5,
                height: 1.25,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PressFeedback extends StatefulWidget {
  const _PressFeedback({required this.child});

  final Widget child;

  @override
  State<_PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<_PressFeedback> {
  bool _pressed = false;
  Timer? _release;

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        _release?.cancel();
        setState(() => _pressed = true);
      },
      onPointerUp: (_) {
        _release?.cancel();
        _release = Timer(const Duration(milliseconds: 90), () {
          if (mounted) setState(() => _pressed = false);
        });
      },
      onPointerCancel: (_) {
        _release?.cancel();
        setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
