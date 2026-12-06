import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/localization/app_localizations.dart';
import '../core/theme/app_colors.dart';
import 'app_route.dart';
import 'main_navigation_layout.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.selectedTab,
    required this.onTabChanged,
    required this.home,
    required this.appointments,
    required this.ai,
    required this.results,
    required this.profile,
  });

  final MainTab selectedTab;
  final ValueChanged<MainTab> onTabChanged;
  final Widget home;
  final Widget appointments;
  final Widget ai;
  final Widget results;
  final Widget profile;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final Set<MainTab> _visited = {};

  @override
  Widget build(BuildContext context) {
    _visited.add(widget.selectedTab);
    final pages = {
      MainTab.home: widget.home,
      MainTab.appointments: widget.appointments,
      MainTab.ai: widget.ai,
      MainTab.results: widget.results,
      MainTab.profile: widget.profile,
    };

    return MainNavigationLayout(
      bottomSpace: MainNavigationLayout.bottomObstruction(context),
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final entry in pages.entries)
                    if (_visited.contains(entry.key))
                      Offstage(
                        key: ValueKey(entry.key),
                        offstage: widget.selectedTab != entry.key,
                        child: ExcludeFocus(
                          excluding: widget.selectedTab != entry.key,
                          child: TickerMode(
                            enabled: widget.selectedTab == entry.key,
                            child: RepaintBoundary(child: entry.value),
                          ),
                        ),
                      ),
                ],
              ),
            ),
            if (!MainNavigationLayout.keyboardVisible(context))
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  minimum: const EdgeInsets.fromLTRB(
                    12,
                    0,
                    12,
                    MainNavigationLayout.bottomMargin,
                  ),
                  child: _GlassTabBar(
                    selectedTab: widget.selectedTab,
                    onChanged: widget.onTabChanged,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GlassTabBar extends StatefulWidget {
  const _GlassTabBar({required this.selectedTab, required this.onChanged});

  final MainTab selectedTab;
  final ValueChanged<MainTab> onChanged;

  @override
  State<_GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<_GlassTabBar> {
  FragmentShader? _glassShader;
  ImageFilter _glassFilter = ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5);

  @override
  void initState() {
    super.initState();
    if (ImageFilter.isShaderFilterSupported) _loadGlassShader();
  }

  Future<void> _loadGlassShader() async {
    try {
      final program = await FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      );
      if (!mounted) return;
      final shader = program.fragmentShader();
      setState(() {
        _glassShader = shader;
        _glassFilter = ImageFilter.shader(shader);
      });
    } catch (_) {
      // Backdrop blur remains available if the shader cannot be loaded.
    }
  }

  @override
  void dispose() {
    _glassShader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (MainTab.home, Icons.home_rounded, AppLocalizations.t('home')),
      (
        MainTab.appointments,
        Icons.calendar_month_rounded,
        AppLocalizations.t('bookings'),
      ),
      (MainTab.ai, Icons.auto_awesome_rounded, AppLocalizations.t('ai_tab')),
      (MainTab.results, Icons.science_rounded, AppLocalizations.t('results')),
      (MainTab.profile, Icons.person_rounded, AppLocalizations.t('profile')),
    ];
    final activeIndex = items.indexWhere(
      (item) => item.$1 == widget.selectedTab,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: BackdropFilter(
          filter: _glassFilter,
          child: RepaintBoundary(
            child: Container(
              height: MainNavigationLayout.barHeight,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(36),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.42),
                    Colors.white.withValues(alpha: 0.19),
                    const Color(0xFFDCEFF0).withValues(alpha: 0.29),
                  ],
                  stops: const [0, 0.57, 1],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.88),
                  width: 1.4,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth = constraints.maxWidth / items.length;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.38),
                              ),
                            ),
                          ),
                        ),
                      ),
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment(-1 + activeIndex * 0.5, 0),
                        child: SizedBox(
                          width: itemWidth - 2,
                          height: 52,
                          child: const RepaintBoundary(
                            child: _LiquidActiveBlob(),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final item in items)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => widget.onChanged(item.$1),
                                child: _TabButton(
                                  icon: item.$2,
                                  label: item.$3,
                                  active: widget.selectedTab == item.$1,
                                  isCenter: item.$1 == MainTab.ai,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidActiveBlob extends StatelessWidget {
  const _LiquidActiveBlob();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.76),
            Colors.white.withValues(alpha: 0.27),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.92),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.66),
            blurRadius: 8,
            offset: const Offset(-2, -2),
          ),
          BoxShadow(
            color: AppColors.teal800.withValues(alpha: 0.11),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.isCenter,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool isCenter;

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.teal800;
    final inactiveColor = AppColors.ink300;

    return AnimatedScale(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      scale: active ? 1.04 : 1,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            width: 30,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.transparent),
            ),
            child: Icon(
              icon,
              color: active ? activeColor : inactiveColor,
              size: isCenter ? 20 : 18,
            ),
          ),
          const SizedBox(height: 1),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            style: TextStyle(
              color: active ? activeColor : AppColors.ink400,
              fontSize: 9,
              fontWeight: active ? FontWeight.w900 : FontWeight.w800,
            ),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
