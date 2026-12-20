/// Petites fonctions de dates en français (sans dépendance externe).
library;

const _jours = [
  'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'
];
const _mois = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Premier jour de la semaine contenant [d] (dimanche ou lundi).
DateTime startOfWeek(DateTime d, {required bool mondayFirst}) {
  final day = dateOnly(d);
  final firstWeekday = mondayFirst ? DateTime.monday : DateTime.sunday;
  final back = (day.weekday - firstWeekday + 7) % 7;
  return DateTime(day.year, day.month, day.day - back);
}

List<DateTime> weekDays(DateTime start) =>
    List.generate(7, (i) => DateTime(start.year, start.month, start.day + i));

String dayName(DateTime d) => _jours[d.weekday - 1];

String capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// « Lundi 21 déc. »
String dayTitle(DateTime d) =>
    '${capitalize(dayName(d))} ${d.day} ${_mois[d.month - 1]}';

/// « 20 – 26 déc. » ou « 27 déc. – 2 janv. »
String weekLabel(DateTime start) {
  final end = DateTime(start.year, start.month, start.day + 6);
  if (start.month == end.month) {
    return '${start.day} – ${end.day} ${_mois[end.month - 1]}';
  }
  return '${start.day} ${_mois[start.month - 1]} – ${end.day} ${_mois[end.month - 1]}';
}
