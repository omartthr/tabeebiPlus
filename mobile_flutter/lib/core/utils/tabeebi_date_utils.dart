import '../localization/app_localizations.dart';
import '../../data/models/tabeebi_models.dart';

const _enMonthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _enWeekdaysShort = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

const _localizedMonths = <String, List<String>>{
  'en': _enMonthsShort,
  'tr': [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ],
  'ar': [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ],
  'ku': [
    'کانوونی دووەم',
    'شوبات',
    'ئازار',
    'نیسان',
    'ئایار',
    'حوزەیران',
    'تەممووز',
    'ئاب',
    'ئەیلوول',
    'تشرینی یەکەم',
    'تشرینی دووەم',
    'کانوونی یەکەم',
  ],
};

const _localizedWeekdays = <String, List<String>>{
  'en': _enWeekdaysShort,
  'tr': ['Paz', 'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt'],
  'ar': ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'],
  'ku': ['یەکشەممە', 'دووشەممە', 'سێشەممە', 'چوارشەممە', 'پێنجشەممە', 'هەینی', 'شەممە'],
};

String localizedWeekdayShort(String enShortOrKey) {
  final idx = _enWeekdaysShort.indexWhere(
    (d) => d.toLowerCase() == enShortOrKey.trim().toLowerCase(),
  );
  if (idx < 0) return enShortOrKey;
  final list =
      _localizedWeekdays[AppLocalizations.currentLanguage] ?? _enWeekdaysShort;
  return list[idx];
}

String localizedMonthShort(String enShortOrIndex) {
  final asInt = int.tryParse(enShortOrIndex);
  final idx = asInt != null
      ? asInt - 1
      : _enMonthsShort.indexWhere(
          (m) => m.toLowerCase() == enShortOrIndex.trim().toLowerCase(),
        );
  if (idx < 0 || idx >= 12) return enShortOrIndex;
  final list =
      _localizedMonths[AppLocalizations.currentLanguage] ?? _enMonthsShort;
  return list[idx];
}

/// Formats ISO dates ("2026-12-09"), English short dates ("Wed Dec 9",
/// "Apr 28"), or relative words ("Today", "Tomorrow") into the current app
/// language dynamically at render time.
String formatLocalizedDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '-';

  final lower = trimmed.toLowerCase();
  if (lower == 'today') return AppLocalizations.t('today_word');
  if (lower == 'tomorrow') return AppLocalizations.t('tomorrow_word');

  final lang = AppLocalizations.currentLanguage;
  final months = _localizedMonths[lang] ?? _enMonthsShort;
  final weekdays = _localizedWeekdays[lang] ?? _enWeekdaysShort;

  // ISO date: YYYY-MM-DD
  final iso = DateTime.tryParse(trimmed);
  if (iso != null) {
    final wd = weekdays[iso.weekday % 7];
    final mon = months[iso.month - 1];
    return lang == 'tr' ? '${iso.day} $mon $wd' : '$wd $mon ${iso.day}';
  }

  // English short format: "Wed Dec 9"
  final fullMatch = RegExp(
    r'^(Sun|Mon|Tue|Wed|Thu|Fri|Sat)\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+(\d{1,2})$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  if (fullMatch != null) {
    final wd = localizedWeekdayShort(fullMatch.group(1)!);
    final mon = localizedMonthShort(fullMatch.group(2)!);
    final dayNum = fullMatch.group(3)!;
    return lang == 'tr' ? '$dayNum $mon $wd' : '$wd $mon $dayNum';
  }

  // English month+day format: "Apr 28"
  final mdMatch = RegExp(
    r'^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+(\d{1,2})$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  if (mdMatch != null) {
    final mon = localizedMonthShort(mdMatch.group(1)!);
    final dayNum = mdMatch.group(2)!;
    return lang == 'tr' ? '$dayNum $mon' : '$mon $dayNum';
  }

  return trimmed;
}

String formatLocalizedResultDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '-';
  final date = DateTime.tryParse(trimmed);
  if (date == null) return formatLocalizedDate(trimmed);
  final months =
      _localizedMonths[AppLocalizations.currentLanguage] ?? _enMonthsShort;
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

List<Day> generateDays({DateTime? from}) {
  final now = from ?? DateTime.now();

  return List.generate(7, (index) {
    final date = DateTime(now.year, now.month, now.day + index);
    final dayName = _enWeekdaysShort[date.weekday % 7];
    final monthName = _enMonthsShort[date.month - 1];
    final monthNum = date.month.toString().padLeft(2, '0');
    final dayNum = date.day.toString().padLeft(2, '0');

    return Day(
      day: dayName,
      num: date.day,
      month: monthName,
      full: '$dayName $monthName ${date.day}',
      key: '${date.year}-$monthNum-$dayNum',
    );
  });
}

bool isAppointmentPast(String date, String time) {
  final parsedDate = DateTime.tryParse(date);
  if (parsedDate == null) return false;

  final parts = time.split(':');
  if (parts.length < 2) return false;

  final hour = int.tryParse(parts[0]) ?? 0;
  final minute = int.tryParse(parts[1].replaceAll(RegExp(r'\D'), '')) ?? 0;
  final appointmentDate = DateTime(
    parsedDate.year,
    parsedDate.month,
    parsedDate.day,
    hour,
    minute,
  );

  return appointmentDate.isBefore(DateTime.now());
}

String iqd(int value) {
  final raw = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final remaining = raw.length - i;
    buffer.write(raw[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}
