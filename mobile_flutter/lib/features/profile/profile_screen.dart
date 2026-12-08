import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../data/models/tabeebi_models.dart';
import '../../data/repositories/tabeebi_repository.dart';
import '../../app/app_route.dart'; // For MainTab enum
import '../../shared/widgets/liquid_glass_surface.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.repository,
    required this.currentLanguage,
    required this.onLanguageChanged,
    required this.onNavigateToTab,
    required this.onHelp,
    required this.onPrivacy,
    required this.onSignOut,
  });

  final UserData? user;
  final TabeebiRepository repository;
  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<MainTab> onNavigateToTab;
  final VoidCallback onHelp;
  final VoidCallback onPrivacy;
  final VoidCallback onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  PatientCounts? _counts;
  String? _editedName;
  bool _loadingCounts = true;
  bool? _wasActive;

  @override
  void initState() {
    super.initState();
    _editedName = widget.user?.name;
    _fetchCounts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_wasActive == false && active) _fetchCounts();
    _wasActive = active;
  }

  Future<void> _fetchCounts() async {
    if (widget.user == null) return;
    setState(() => _loadingCounts = true);
    try {
      final res = await widget.repository.getPatientCounts();
      if (mounted) {
        setState(() {
          _counts = res;
          _loadingCounts = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingCounts = false);
      }
    }
  }

  String get displayName =>
      _editedName ?? widget.user?.name ?? AppLocalizations.t('user_default');
  String get displayPhone {
    final raw = widget.user?.phone.trim() ?? '';
    if (raw.isEmpty) return '+964 750 123 4567';

    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return raw;

    var local = digits;
    if (local.startsWith('00964')) {
      local = local.substring(5);
    }
    while (local.startsWith('964') && local.length > 10) {
      local = local.substring(3);
    }
    if (local.startsWith('0')) {
      local = local.substring(1);
    }

    return '+964 ${_formatLocalPhone(local)}';
  }

  String _formatLocalPhone(String digits) {
    if (digits.length <= 3) return digits;
    if (digits.length <= 6)
      return '${digits.substring(0, 3)} ${digits.substring(3)}';
    return '${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6)}';
  }

  String get initials {
    final cleanName = displayName.trim();
    if (cleanName.isEmpty) return '?';
    final parts = cleanName.split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  String get nativeLanguageLabel {
    switch (widget.currentLanguage) {
      case 'tr':
        return 'Türkçe';
      case 'ar':
        return 'العربية';
      case 'ku':
        return 'کوردی';
      default:
        return 'English';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchCounts,
          color: AppColors.teal800,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 118),
            children: [
              Text(
                AppLocalizations.t('profile_title'),
                style: const TextStyle(
                  color: AppColors.ink900,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              LiquidGlassSurface(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    // Avatar
                    GestureDetector(
                      onTap: _openEditName,
                      child: Stack(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFFFFF), Color(0xFFF9F9F9)],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0x0A000000),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initials,
                              style: const TextStyle(
                                color: AppColors.teal800,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 21,
                              height: 21,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.teal800.withValues(
                                    alpha: 0.16,
                                  ),
                                  width: 1.2,
                                ),
                              ),
                              child: const Icon(
                                Icons.edit_rounded,
                                size: 11,
                                color: AppColors.teal800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink900,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            displayPhone,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink500,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          if (widget.user?.patientCode != null) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.teal800.withValues(
                                  alpha: 0.05,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.teal800.withValues(
                                    alpha: 0.10,
                                  ),
                                ),
                              ),
                              child: Text(
                                '#${widget.user!.patientCode}',
                                style: const TextStyle(
                                  color: AppColors.teal800,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _MenuCard(
                tiles: [
                  _Tile(
                    icon: Icons.calendar_month_rounded,
                    title: AppLocalizations.t('my_bookings'),
                    subtitle: _loadingCounts
                        ? AppLocalizations.t('loading')
                        : '${_counts?.appointments ?? 0} ${AppLocalizations.t('upcoming')}',
                    onTap: () => widget.onNavigateToTab(MainTab.appointments),
                  ),
                  _Tile(
                    icon: Icons.file_copy_rounded,
                    title: AppLocalizations.t('my_results'),
                    subtitle: _loadingCounts
                        ? AppLocalizations.t('loading')
                        : '${_counts?.results ?? 0} ${AppLocalizations.t('reports')}',
                    onTap: () => widget.onNavigateToTab(MainTab.results),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Account section
              _SectionLabel(label: AppLocalizations.t('about').toUpperCase()),
              const SizedBox(height: 8),
              _MenuCard(
                tiles: [
                  _Tile(
                    icon: Icons.support_agent_rounded,
                    title: AppLocalizations.t('help_center'),
                    onTap: widget.onHelp,
                  ),
                  _Tile(
                    icon: Icons.privacy_tip_outlined,
                    title: AppLocalizations.t('privacy'),
                    onTap: widget.onPrivacy,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Preferences
              _SectionLabel(
                label: AppLocalizations.t('permissions').toUpperCase(),
              ),
              const SizedBox(height: 8),
              _MenuCard(
                tiles: [
                  _Tile(
                    icon: Icons.language_rounded,
                    title: AppLocalizations.t('language'),
                    rightLabel: nativeLanguageLabel,
                    onTap: () => _showLanguagePicker(context),
                  ),
                  _Tile(
                    icon: Icons.notifications_outlined,
                    title: AppLocalizations.t('notif_title'),
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Session
              _MenuCard(
                tiles: [
                  _Tile(
                    icon: Icons.logout_rounded,
                    title: AppLocalizations.t('logout'),
                    danger: true,
                    onTap: () => _confirmSignOut(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  AppLocalizations.t('app_version_footer'),
                  style: const TextStyle(
                    color: AppColors.ink400,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openEditName() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: displayName),
    );
    if (!mounted) return;
    if (result != null && result.isNotEmpty) {
      setState(() => _editedName = result);
    }
  }

  void _showLanguagePicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.t('select_language'),
              style: const TextStyle(
                color: AppColors.ink900,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
            for (final lang in [
              ('English', 'en', false),
              ('Türkçe', 'tr', false),
              ('العربية', 'ar', true),
              ('کوردی', 'ku', true),
            ])
              ListTile(
                title: Text(lang.$1),
                trailing: Text(
                  lang.$2.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.teal800,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                subtitle: lang.$3
                    ? Text(AppLocalizations.t('rtl_layout'))
                    : null,
                onTap: () {
                  widget.onLanguageChanged(lang.$2);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _ProfileDialogSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.t('logout'),
              style: const TextStyle(
                color: AppColors.ink900,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.t('logout_confirm'),
              style: const TextStyle(color: AppColors.ink500, fontSize: 14),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(AppLocalizations.t('cancel_btn_text')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.red500,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(AppLocalizations.t('logout')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) widget.onSignOut();
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ProfileDialogSurface(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.t('edit_profile'),
            style: const TextStyle(
              color: AppColors.ink900,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: AppCardStyle.decoration(radius: 16, elevated: false),
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => Navigator.pop(context, _ctrl.text.trim()),
              decoration: InputDecoration(
                hintText: AppLocalizations.t('edit_name'),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.t('cancel_btn_text')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal700,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(AppLocalizations.t('save_changes')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDialogSurface extends StatelessWidget {
  const _ProfileDialogSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: LiquidGlassSurface(
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: AppColors.ink500,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.tiles});
  final List<_Tile> tiles;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      radius: 26,
      child: Column(
        children: tiles.map((tile) {
          final isLast = tiles.last == tile;
          return Column(
            children: [
              _TileWidget(tile: tile),
              if (!isLast)
                Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.56),
                  indent: 18,
                  endIndent: 18,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _Tile {
  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.rightLabel,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? rightLabel;
  final bool danger;
  final VoidCallback onTap;
}

class _TileWidget extends StatelessWidget {
  const _TileWidget({required this.tile});
  final _Tile tile;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: tile.onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: tile.danger
                ? [
                    AppColors.red100.withValues(alpha: 0.65),
                    Colors.white.withValues(alpha: 0.25),
                  ]
                : [const Color(0xFFFFFFFF), const Color(0xFFF9F9F9)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: tile.danger
                ? AppColors.red500.withValues(alpha: 0.16)
                : Colors.white.withValues(alpha: 0.90),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x08000000),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(
          tile.icon,
          size: 20,
          color: tile.danger ? AppColors.red500 : AppColors.teal800,
        ),
      ),
      title: Text(
        tile.title,
        style: TextStyle(
          color: tile.danger ? AppColors.red500 : AppColors.ink900,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      subtitle: tile.subtitle == null
          ? null
          : Text(
              tile.subtitle!,
              style: const TextStyle(
                color: AppColors.ink400,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tile.rightLabel != null)
            Text(
              tile.rightLabel!,
              style: const TextStyle(
                color: AppColors.teal800,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          const SizedBox(width: 4),
          Icon(
            AppLocalizations.isRtl
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
            color: tile.danger ? AppColors.red500 : AppColors.ink400,
          ),
        ],
      ),
    );
  }
}
