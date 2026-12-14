import 'package:drift/drift.dart';

import '../domain/app_module.dart';

/// Saves a set of modules as text such as "money,time,health".
///
/// The order is always the order of [AppModule], so the same set is always
/// saved as the same text. Ids this version does not know (for example from a
/// newer version of the app) are skipped instead of crashing the app.
class AppModuleSetConverter extends TypeConverter<Set<AppModule>, String> {
  const AppModuleSetConverter();

  @override
  Set<AppModule> fromSql(String fromDb) {
    final modules = <AppModule>{};
    for (final id in fromDb.split(',')) {
      final module = AppModule.fromId(id.trim());
      if (module != null) modules.add(module);
    }
    return modules;
  }

  @override
  String toSql(Set<AppModule> value) {
    final ordered = AppModule.values.where(value.contains);
    return ordered.map((module) => module.id).join(',');
  }
}
