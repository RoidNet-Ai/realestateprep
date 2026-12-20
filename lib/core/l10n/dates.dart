/// Dates the app shows a person. The model stores ISO strings for keys and
/// storage; a row someone scrolls reads "18 Dec 2026", not "2026-12-18".
const _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "18 Dec 2026" from an ISO string. An unparseable string is returned as it
/// came rather than throwing: a bad row is better than a crashed screen.
String readableIsoDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';
}
