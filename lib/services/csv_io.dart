/// Minimal CSV helpers for the attendance export/import format.
///
/// Format: `date,subject,class_id,status`
/// - `date` is `yyyy-MM-dd`
/// - `status` is the attendance code: `P`, `A`, `O` or `-` (unmarked)
///
/// Quoted fields are supported, so subjects containing commas survive a
/// round trip through a spreadsheet.
library;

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

/// Parses a single CSV line, honoring quoted fields and doubled quotes.
List<String> parseCsvLine(String line) {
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
    } else if (ch == ',') {
      out.add(buffer.toString());
      buffer.clear();
    } else {
      buffer.write(ch);
    }
  }
  out.add(buffer.toString());
  return out;
}
