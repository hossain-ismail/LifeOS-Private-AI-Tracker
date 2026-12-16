import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/health/presentation/health_labels.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';

void main() {
  test('times are read with AM and PM', () {
    String at(int h, int m) => clockText(h * 60 + m, AppLanguage.english);
    expect(at(0, 0), '12:00 AM');
    expect(at(0, 5), '12:05 AM');
    expect(at(8, 0), '8:00 AM');
    expect(at(11, 59), '11:59 AM');
    expect(at(12, 0), '12:00 PM');
    expect(at(13, 30), '1:30 PM');
    expect(at(23, 59), '11:59 PM');
  });

  test('with Bengali digits', () {
    expect(clockText(22 * 60 + 5, AppLanguage.bengali), '১০:০৫ PM');
  });
}
