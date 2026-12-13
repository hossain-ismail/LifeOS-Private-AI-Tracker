/// The parts of LifeOS a user can switch on or off.
enum AppModule {
  money('money'),
  time('time'),
  health('health'),

  /// Optional and off by default (only people on regular medicine need it).
  /// It has no tab of its own; it only turns on medicine screens inside Health.
  medicines('medicines');

  const AppModule(this.id);

  /// Stable text saved in the database. Never rename these.
  final String id;

  /// Modules that get a tab. At least one must stay on.
  static const Set<AppModule> main = {money, time, health};

  /// What a new user starts with.
  static const Set<AppModule> defaults = main;

  static AppModule? fromId(String id) {
    for (final module in values) {
      if (module.id == id) return module;
    }
    return null;
  }
}
