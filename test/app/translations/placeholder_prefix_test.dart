import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/translations/strings.dart';

/// Placeholders are replaced by name, so one that is the start of another
/// ("@other" and "@otherAmount") would mangle the longer one.
void main() {
  test('no placeholder is the beginning of another in the same string', () {
    final re = RegExp(r'@\w+');
    for (final s in Strings.all) {
      for (final text in [s.en, s.bn]) {
        final names = re.allMatches(text).map((m) => m[0]!).toSet().toList();
        for (final a in names) {
          for (final b in names) {
            if (a != b) {
              expect(
                b.startsWith(a),
                isFalse,
                reason: '${s.key}: $a is the start of $b',
              );
            }
          }
        }
      }
    }
  });
}
