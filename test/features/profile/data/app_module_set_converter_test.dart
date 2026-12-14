import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/profile/data/app_module_set_converter.dart';
import 'package:lifeos/features/profile/domain/app_module.dart';

void main() {
  const converter = AppModuleSetConverter();

  test('saves modules in a fixed order, whatever order the set has', () {
    final shuffled = {AppModule.health, AppModule.money, AppModule.time};
    expect(converter.toSql(shuffled), 'money,time,health');
    expect(
      converter.toSql({AppModule.medicines, AppModule.money}),
      'money,medicines',
    );
  });

  test('every set survives a round trip', () {
    for (final set in [
      <AppModule>{},
      {AppModule.money},
      {AppModule.time, AppModule.medicines},
      AppModule.values.toSet(),
    ]) {
      expect(converter.fromSql(converter.toSql(set)), set);
    }
  });

  test('an empty set is saved as empty text and read back as empty', () {
    expect(converter.toSql({}), '');
    expect(converter.fromSql(''), isEmpty);
  });

  test('ids from a newer version of the app are skipped, not fatal', () {
    expect(converter.fromSql('money,goals,health'), {
      AppModule.money,
      AppModule.health,
    });
  });

  test('stray spaces around ids are tolerated', () {
    expect(converter.fromSql(' money , time '), {
      AppModule.money,
      AppModule.time,
    });
  });
}
