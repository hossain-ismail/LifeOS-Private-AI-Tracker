import 'dart:convert';
import 'dart:typed_data';

/// Writes rows as a CSV file that Excel and Google Sheets open correctly,
/// Bangla included.
abstract class Csv {
  static Uint8List encode(List<List<String>> rows) {
    final text = rows.map((r) => r.map(_field).join(',')).join('\r\n');
    // The mark at the start tells Excel the file is UTF-8.
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$text\r\n')]);
  }

  static String _field(String value) {
    // A spreadsheet would run text such as "=HYPERLINK(...)" as a formula.
    final safe = value.startsWith(RegExp('[=+\\-@\t\r]')) ? "'$value" : value;
    if (!safe.contains(RegExp('[",\r\n]'))) return safe;
    return '"${safe.replaceAll('"', '""')}"';
  }
}
