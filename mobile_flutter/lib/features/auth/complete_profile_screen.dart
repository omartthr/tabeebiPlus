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
  DateTime? birthDate;
  bool saving = false;

  int? get calculatedAge {
    final d = birthDate;
    if (d == null) return widget.user.age;
    final now = DateTime.now();
    var years = now.year - d.year;
    if (now.month < d.month || (now.month == d.month && now.day < d.day)) {
      years--;
    }
    return years.clamp(1, 120);
  }

  bool get valid {
    final a = calculatedAge;
    return firstName.text.trim().length >= 2 &&
        lastName.text.trim().length >= 2 &&
        a != null &&
        a >= 1 &&
        a <= 120;
  }

  String get formattedBirthDate {
    final d = birthDate;
    if (d == null) return '';
    final months = _monthLabels();
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    super.dispose();
  }

  Future<void> _openBirthDatePicker() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final initial =
        birthDate ?? DateTime(now.year - (widget.user.age ?? 25), 1, 1);

    final picked = await showGeneralDialog<DateTime>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'birth_date_picker',
      barrierColor: AppColors.ink900.withValues(alpha: 0.34),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, animation, secondary) => const SizedBox.shrink(),
      transitionBuilder: (ctx, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.14),
              end: Offset.zero,
            ).animate(curved),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _BirthDateCalendarSheet(initialDate: initial),
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      HapticFeedback.lightImpact();
      setState(() => birthDate = picked);
    }
  }

  Future<void> _submit() async {
    final a = calculatedAge;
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
    final listenable = Listenable.merge([firstName, lastName]);
    final ageVal = calculatedAge;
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
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) {
                          if (birthDate == null) _openBirthDatePicker();
                        },
                        decoration: _hintDecoration('Yılmaz'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Label(AppLocalizations.t('birth_date_label')),
                    const SizedBox(height: 8),
                    _BirthDateField(
                      key: const ValueKey('birth-date-field'),
                      formattedDate: formattedBirthDate,
                      age: ageVal,
                      onTap: _openBirthDatePicker,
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

class _BirthDateField extends StatelessWidget {
  const _BirthDateField({
    super.key,
    required this.formattedDate,
    required this.age,
    required this.onTap,
  });

  final String formattedDate;
  final int? age;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = formattedDate.isNotEmpty;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: AppCardStyle.decoration(radius: 16, elevated: false),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.teal700,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hasValue
                      ? formattedDate
                      : AppLocalizations.t('select_birth_date'),
                  style: TextStyle(
                    color: hasValue ? AppColors.ink900 : AppColors.ink400,
                    fontSize: 16,
                    fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: age != null
                    ? Container(
                        key: ValueKey('age-$age'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: AppCardStyle.decoration(radius: 999),
                        child: Text(
                          '$age ${AppLocalizations.t('years_old')}',
                          style: const TextStyle(
                            color: AppColors.ink900,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        key: ValueKey('chev'),
                        color: AppColors.ink400,
                        size: 20,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _CalView { day, month, year }

class _BirthDateCalendarSheet extends StatefulWidget {
  const _BirthDateCalendarSheet({required this.initialDate});

  final DateTime initialDate;

  @override
  State<_BirthDateCalendarSheet> createState() =>
      _BirthDateCalendarSheetState();
}

class _BirthDateCalendarSheetState extends State<_BirthDateCalendarSheet> {
  late DateTime selected = widget.initialDate;
  late int viewYear = widget.initialDate.year;
  late int viewMonth = widget.initialDate.month;
  _CalView mode = _CalView.day;

  int get maxYear => DateTime.now().year - 1;
  static const int minYear = 1935;

  int get previewAge {
    final now = DateTime.now();
    var years = now.year - selected.year;
    if (now.month < selected.month ||
        (now.month == selected.month && now.day < selected.day)) {
      years--;
    }
    return years.clamp(1, 120);
  }

  void _shiftMonth(int delta) {
    HapticFeedback.selectionClick();
    var m = viewMonth + delta;
    var y = viewYear;
    if (m < 1) {
      m = 12;
      y--;
    } else if (m > 12) {
      m = 1;
      y++;
    }
    if (y < minYear || y > maxYear) return;
    setState(() {
      viewMonth = m;
      viewYear = y;
    });
  }

  @override
  Widget build(BuildContext context) {
    final months = _monthLabels();
    final weekdays = _weekdayLabels();
    final daysInMonth = DateUtils.getDaysInMonth(viewYear, viewMonth);
    final leadingBlanks = (DateTime(viewYear, viewMonth, 1).weekday - 1) % 7;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: LiquidGlassSurface(
            radius: 28,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCDCDC),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppLocalizations.t('select_birth_date'),
                        style: const TextStyle(
                          color: AppColors.ink900,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: AppCardStyle.decoration(radius: 999),
                      child: Text(
                        '$previewAge ${AppLocalizations.t('years_old')}',
                        style: const TextStyle(
                          color: AppColors.ink900,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (mode == _CalView.day)
                      _NavIconButton(
                        icon: Icons.chevron_left_rounded,
                        onTap: () => _shiftMonth(-1),
                      )
                    else
                      const SizedBox(width: 36),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _ModePill(
                            label: months[viewMonth - 1],
                            active: mode == _CalView.month,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                mode = mode == _CalView.month
                                    ? _CalView.day
                                    : _CalView.month;
                              });
                            },
                          ),
                          const SizedBox(width: 8),
                          _ModePill(
                            key: const ValueKey('cal-year-pill'),
                            label: '$viewYear',
                            active: mode == _CalView.year,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                mode = mode == _CalView.year
                                    ? _CalView.day
                                    : _CalView.year;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    if (mode == _CalView.day)
                      _NavIconButton(
                        icon: Icons.chevron_right_rounded,
                        onTap: () => _shiftMonth(1),
                      )
                    else
                      const SizedBox(width: 36),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 256,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.96, end: 1).animate(anim),
                        child: child,
                      ),
                    ),
                    child: mode == _CalView.year
                        ? _buildYearGrid()
                        : mode == _CalView.month
                        ? _buildMonthGrid(months)
                        : _buildDayGrid(
                            weekdays: weekdays,
                            daysInMonth: daysInMonth,
                            leadingBlanks: leadingBlanks,
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.teal600,
                        AppColors.teal700,
                        AppColors.teal800,
                      ],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x240D4A46),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: FilledButton(
                    key: const ValueKey('cal-confirm-btn'),
                    onPressed: () => Navigator.pop(context, selected),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      AppLocalizations.t('ok'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildYearGrid() {
    final years = [for (var y = maxYear; y >= minYear; y--) y];
    return GridView.builder(
      key: const ValueKey('cal-years'),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.35,
      ),
      itemCount: years.length,
      itemBuilder: (context, index) {
        final y = years[index];
        final isSel = y == viewYear;
        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            final maxDay = DateUtils.getDaysInMonth(y, viewMonth);
            setState(() {
              viewYear = y;
              selected = DateTime(
                y,
                viewMonth,
                selected.day.clamp(1, maxDay),
              );
              mode = _CalView.month;
            });
          },
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.center,
            decoration: isSel
                ? BoxDecoration(
                    color: AppColors.teal700,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F0D4A46),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  )
                : AppCardStyle.decoration(radius: 14, elevated: false),
            child: Text(
              '$y',
              style: TextStyle(
                color: isSel ? Colors.white : AppColors.ink900,
                fontSize: 14,
                fontWeight: isSel ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMonthGrid(List<String> months) {
    return GridView.builder(
      key: const ValueKey('cal-months'),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.1,
      ),
      itemCount: 12,
      itemBuilder: (context, index) {
        final m = index + 1;
        final isSel = m == viewMonth;
        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            final maxDay = DateUtils.getDaysInMonth(viewYear, m);
            setState(() {
              viewMonth = m;
              selected = DateTime(
                viewYear,
                m,
                selected.day.clamp(1, maxDay),
              );
              mode = _CalView.day;
            });
          },
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.center,
            decoration: isSel
                ? BoxDecoration(
                    color: AppColors.teal700,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F0D4A46),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  )
                : AppCardStyle.decoration(radius: 14, elevated: false),
            child: Text(
              months[index],
              style: TextStyle(
                color: isSel ? Colors.white : AppColors.ink900,
                fontSize: 14,
                fontWeight: isSel ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDayGrid({
    required List<String> weekdays,
    required int daysInMonth,
    required int leadingBlanks,
  }) {
    final totalCells = leadingBlanks + daysInMonth;
    return Column(
      key: ValueKey('cal-days-$viewYear-$viewMonth'),
      children: [
        Row(
          children: [
            for (final w in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    style: const TextStyle(
                      color: AppColors.ink400,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.15,
            ),
            itemCount: totalCells,
            itemBuilder: (context, index) {
              if (index < leadingBlanks) return const SizedBox.shrink();
              final day = index - leadingBlanks + 1;
              final isSel =
                  selected.year == viewYear &&
                  selected.month == viewMonth &&
                  selected.day == day;
              return InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    selected = DateTime(viewYear, viewMonth, day);
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.teal700 : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$day',
                    style: TextStyle(
                      color: isSel ? Colors.white : AppColors.ink900,
                      fontSize: 14,
                      fontWeight: isSel ? FontWeight.w900 : FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: active
            ? BoxDecoration(
                color: AppColors.teal700,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F0D4A46),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              )
            : AppCardStyle.decoration(radius: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : AppColors.ink900,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              active
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: active ? Colors.white : AppColors.ink700,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIconButton extends StatelessWidget {
  const _NavIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 38,
        height: 38,
        decoration: AppCardStyle.decoration(radius: 14),
        child: Icon(icon, color: AppColors.ink900, size: 20),
      ),
    );
  }
}

List<String> _monthLabels() {
  switch (AppLocalizations.currentLanguage) {
    case 'tr':
      return const [
        'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
        'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
      ];
    case 'ar':
      return const [
        'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
        'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
      ];
    case 'ku':
      return const [
        'کانوون٢', 'شوبات', 'ئازار', 'نیسان', 'ئایار', 'حوزەیران',
        'تەمموز', 'ئاب', 'ئەیلوول', 'تشرین١', 'تشرین٢', 'کانوون١',
      ];
    default:
      return const [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
  }
}

List<String> _weekdayLabels() {
  switch (AppLocalizations.currentLanguage) {
    case 'tr':
      return const ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pa'];
    case 'ar':
      return const ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
    case 'ku':
      return const ['د', 'س', 'چ', 'پ', 'ه', 'ش', 'ی'];
    default:
      return const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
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
