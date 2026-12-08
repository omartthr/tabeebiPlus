import 'package:flutter/material.dart';
import '../../shared/widgets/liquid_glass_surface.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/tabeebi_date_utils.dart';
import '../../data/models/tabeebi_models.dart';
import '../../data/repositories/tabeebi_repository.dart';
import '../../shared/widgets/top_bar.dart';

class DoctorDetailScreen extends StatefulWidget {
  const DoctorDetailScreen({
    super.key,
    required this.doctor,
    required this.repository,
    required this.onBack,
    required this.onBook,
  });

  final Doctor doctor;
  final TabeebiRepository repository;
  final VoidCallback onBack;
  final ValueChanged<Doctor> onBook;

  @override
  State<DoctorDetailScreen> createState() => _DoctorDetailScreenState();
}

class _DoctorDetailScreenState extends State<DoctorDetailScreen> {
  Map<String, dynamic>? schedule;
  bool scheduleLoading = true;

  static const _dayKeys = [
    ('mon', 'day_mon'),
    ('tue', 'day_tue'),
    ('wed', 'day_wed'),
    ('thu', 'day_thu'),
    ('fri', 'day_fri'),
    ('sat', 'day_sat'),
    ('sun', 'day_sun'),
  ];

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    final sched = await widget.repository.getDoctorSchedule(widget.doctor.id);
    if (mounted) {
      setState(() {
        schedule = sched;
        scheduleLoading = false;
      });
    }
  }

  String _hoursText(String dayKey) {
    final closed = AppLocalizations.t('hours_closed');
    if (scheduleLoading) return '...';
    if (schedule == null || schedule![dayKey] == null) return closed;
    final d = schedule![dayKey] as Map?;
    if (d == null) return closed;
    final isOpen = d['isOpen'] == true || d['isOpen'] == 1;
    if (!isOpen) return closed;
    final slots = d['slots'];
    if (slots is! List || slots.isEmpty) return closed;
    final first = slots.first.toString();
    final last = slots.last.toString();
    return '$first – $last';
  }

  Future<void> _openLocationOnMaps(double lat, double lng) async {
    final label = Uri.encodeComponent(widget.doctor.name);
    final candidates = <({Uri uri, LaunchMode mode})>[
      (
        uri: Uri.parse('geo:$lat,$lng?q=$lat,$lng($label)'),
        mode: LaunchMode.externalApplication,
      ),
      (
        uri: Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
        ),
        mode: LaunchMode.externalApplication,
      ),
      (
        uri: Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
        ),
        mode: LaunchMode.platformDefault,
      ),
    ];

    for (final candidate in candidates) {
      try {
        final launched = await launchUrl(candidate.uri, mode: candidate.mode);
        if (launched) return;
      } catch (_) {
        // Try the next URI / launch mode fallback.
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.t('maps_open_failed'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TopBar(
            title: AppLocalizations.t('doctor_profile_title'),
            onBack: widget.onBack,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                // Hero section
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: AppCardStyle.decoration(radius: 26),
                      alignment: Alignment.center,
                      child: Text(
                        widget.doctor.initials,
                        style: const TextStyle(
                          color: AppColors.ink500,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.doctor.name,
                            style: const TextStyle(
                              color: AppColors.ink900,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.doctor.specialty,
                            style: const TextStyle(
                              color: AppColors.ink500,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.amber500,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${widget.doctor.rating.toStringAsFixed(1)} (${widget.doctor.reviews})',
                                style: const TextStyle(
                                  color: AppColors.ink700,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              if (widget.doctor.today) ...[
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(color: AppColors.ink100),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: AppColors.ink400.withValues(
                                            alpha: 0.70,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        AppLocalizations.t('today_badge'),
                                        style: const TextStyle(
                                          color: AppColors.ink700,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Info chips
                Wrap(
                  spacing: 8,
                  children: [
                    _InfoChip(
                      icon: Icons.receipt_long_outlined,
                      label: 'IQD ${iqd(widget.doctor.price)}',
                    ),
                    _InfoChip(
                      icon: Icons.watch_later_outlined,
                      label: AppLocalizations.formatExperience(
                        widget.doctor.exp,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32, color: AppColors.ink100),
                // Location
                if (widget.doctor.locationLat != null &&
                    widget.doctor.locationLng != null) ...[
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openLocationOnMaps(
                      widget.doctor.locationLat!,
                      widget.doctor.locationLng!,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppCardStyle.decoration(radius: 26),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.ink500,
                            size: 24,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${widget.doctor.locationLat!.toStringAsFixed(4)}, ${widget.doctor.locationLng!.toStringAsFixed(4)}',
                                  style: const TextStyle(
                                    color: AppColors.ink700,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  widget.doctor.locationAddress ??
                                      AppLocalizations.t('tap_to_view_maps'),
                                  style: const TextStyle(
                                    color: AppColors.ink500,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.open_in_new_rounded,
                            color: AppColors.ink400,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ] else if (widget.doctor.loc.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: AppCardStyle.decoration(radius: 26),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.ink400,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          widget.doctor.loc,
                          style: const TextStyle(
                            color: AppColors.ink700,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                // Working hours
                Text(
                  AppLocalizations.t('working_hours'),
                  style: const TextStyle(
                    color: AppColors.ink500,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: AppCardStyle.decoration(radius: 26),
                  child: Column(
                    children: _dayKeys.map((d) {
                      final hoursText = _hoursText(d.$1);
                      final isClosed =
                          hoursText == AppLocalizations.t('hours_closed');
                      final isLast = d == _dayKeys.last;
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppLocalizations.t(d.$2),
                                    style: const TextStyle(
                                      color: AppColors.ink700,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Text(
                                  hoursText,
                                  style: TextStyle(
                                    color: isClosed
                                        ? AppColors.red500
                                        : AppColors.ink900,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isLast)
                            Divider(
                              height: 1,
                              color: AppColors.ink100.withValues(alpha: 0.86),
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 110),
              ],
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Container(
              height: 78,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppColors.ink100),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink900.withValues(alpha: 0.07),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.t('consultation_label'),
                          maxLines: 1,
                          style: const TextStyle(
                            color: AppColors.ink500,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'IQD ${iqd(widget.doctor.price)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink900,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => widget.onBook(widget.doctor),
                      child: Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: AppColors.teal700,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: AppShadows.button,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          AppLocalizations.t('book_appointment_btn'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: AppCardStyle.decoration(radius: 26),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.ink500, size: 16),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ink700,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
