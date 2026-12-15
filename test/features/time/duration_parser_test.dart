import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/time/domain/duration_parser.dart';

int? mins(String s) => DurationParser.parse(s).minutes;
DurationError? err(String s) => DurationParser.parse(s).error;

void main() {
  group('hours and minutes as people write them', () {
    final ok = <String, int>{
      '5h': 300,
      '5 h': 300,
      '5H': 300,
      '5 hours': 300,
      '1 hour': 60,
      '5hr': 300,
      '2 hrs': 120,
      '1.5h': 90,
      '0.25h': 15,
      '.5h': 30,
      '90 min': 90,
      '90m': 90,
      '45 minutes': 45,
      '1 minute': 1,
      '2h30m': 150,
      '2h 30m': 150,
      '2 hours 30 minutes': 150,
      '1h5m': 65,
      '1:30': 90,
      '0:45': 45,
      '12:05': 725,
      '  3h  ': 180,
      '24h': 1440,
      '1440m': 1440,
      '23h59m': 1439,
    };
    ok.forEach((input, minutes) {
      test('"$input" = $minutes minutes', () => expect(mins(input), minutes));
    });
  });

  group('Bengali', () {
    final ok = <String, int>{
      '৫ ঘণ্টা': 300,
      '৫ঘণ্টা': 300,
      '৫ ঘন্টা': 300,
      '১.৫ ঘণ্টা': 90,
      '৯০ মিনিট': 90,
      '১ ঘণ্টা ৩০ মিনিট': 90,
      '২ঘণ্টা৩০মিনিট': 150,
      '৫h': 300,
      '১:৩০': 90,
    };
    ok.forEach((input, minutes) {
      test('"$input" = $minutes minutes', () => expect(mins(input), minutes));
    });
  });

  group('refused', () {
    test('empty', () {
      expect(err(''), DurationError.empty);
      expect(err('   '), DurationError.empty);
    });

    test('a bare number has no unit, so it is not guessed', () {
      expect(err('90'), DurationError.unclear);
      expect(err('5'), DurationError.unclear);
      expect(err('৫'), DurationError.unclear);
    });

    for (final s in [
      'abc',
      'h',
      'm',
      '5x',
      '5h5h',
      '30m2h',
      '1.5m',
      '1h-5m',
      '-5h',
      '5 h 3',
      '1:7',
      '1:75',
      '5 days',
      '1,5h',
    ]) {
      test('"$s" is unclear', () => expect(err(s), DurationError.unclear));
    }

    test('zero is too short', () {
      expect(err('0h'), DurationError.tooShort);
      expect(err('0m'), DurationError.tooShort);
      expect(err('0:00'), DurationError.tooShort);
      expect(err('0.001h'), DurationError.tooShort);
    });

    test('more than a day is too long', () {
      expect(err('25h'), DurationError.tooLong);
      expect(err('1441m'), DurationError.tooLong);
      expect(err('24h1m'), DurationError.tooLong);
      expect(err('999:00'), DurationError.tooLong);
    });

    test('a failure carries no minutes, a success no error', () {
      expect(DurationParser.parse('x').isValid, isFalse);
      expect(DurationParser.parse('x').minutes, isNull);
      expect(DurationParser.parse('1h').isValid, isTrue);
      expect(DurationParser.parse('1h').error, isNull);
    });
  });
}
