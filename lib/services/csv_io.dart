/// Minimal CSV helpers for the attendance export/import format.
///
/// Canonical format: `date,subject,class_id,status`
/// - `date` is `yyyy-MM-dd` (other common formats are also accepted on import)
/// - `status` is `P`, `A`, `O` or `-` (unmarked), or the full word
///
/// Import is deliberately forgiving: a UTF-8 BOM, `;` or tab delimiters,
/// reordered/missing columns and quoted fields are all handled so files that
/// went through a spreadsheet still round-trip.
library;

import 'package:intl/intl.dart';

/// Escapes one field for CSV output.
String csvEscape(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

/// Drops a UTF-8 BOM that spreadsheet apps prepend.
String stripBom(String text) =>
    text.startsWith('\uFEFF') ? text.substring(1) : text;

/// Guesses the delimiter from the first line (comma, semicolon or tab).
String detectDelimiter(String line) {
  const candidates = [',', ';', '\t'];
  final counts = {for (final c in candidates) c: 0};
  var inQuotes = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      inQuotes = !inQuotes;
    } else if (!inQuotes && counts.containsKey(ch)) {
      counts[ch] = counts[ch]! + 1;
    }
  }
  var best = ',';
  var max = 0;
  counts.forEach((delimiter, count) {
    if (count > max) {
      max = count;
      best = delimiter;
    }
  });
  return best;
}

/// Parses a single CSV line, honoring quoted fields and doubled quotes.
List<String> parseCsvLine(String line, {String delimiter = ','}) {
  final out = <String>[];
  final buffer = StringBuffer();
  var inQuotes = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        buffer.write(ch);
      }
    } else if (ch == '"') {
      inQuotes = true;
    } else if (ch == delimiter) {
      out.add(buffer.toString());
      buffer.clear();
    } else {
      buffer.write(ch);
    }
  }
  out.add(buffer.toString());
  return out;
}

/// Parses the date formats a spreadsheet is likely to produce.
DateTime? parseCsvDate(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final iso = DateTime.tryParse(s);
  if (iso != null) return DateTime(iso.year, iso.month, iso.day);
  const patterns = [
    'd/M/yyyy',
    'M/d/yyyy',
    'd-M-yyyy',
    'd.M.yyyy',
    'd MMM yyyy',
    'MMM d, yyyy',
    'MMM d yyyy',
  ];
  for (final pattern in patterns) {
    try {
      final d = DateFormat(pattern).parseStrict(s);
      return DateTime(d.year, d.month, d.day);
    } catch (_) {
      // Try the next format.
    }
  }
  return null;
}
