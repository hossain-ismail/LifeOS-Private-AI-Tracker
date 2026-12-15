/// An activity category that ships with the app.
class DefaultActivity {
  const DefaultActivity(this.key, this.iconKey, this.colorValue);

  final String key;
  final String iconKey;
  final int colorValue;
}

/// The categories every new user starts with, in order: things anyone does,
/// whatever their job. (Older installs may also have Coding, Office work and
/// Side project from an earlier version; those keep their names.) The words come from
/// the translations by key, so they follow the app language.
abstract class DefaultActivities {
  static const List<DefaultActivity> all = [
    DefaultActivity('learning', 'school', 0xFF0F766E),
    DefaultActivity('work', 'business_center', 0xFF4F5BD5),
    DefaultActivity('reading', 'menu_book', 0xFF7C3AED),
    DefaultActivity('household', 'home', 0xFFB7791F),
    DefaultActivity('hobby', 'palette', 0xFFC2185B),
    DefaultActivity('other_time', 'more_horiz', 0xFF6B7A73),
  ];

  /// The colours a user can pick for a category of their own.
  static const List<int> colors = [
    0xFF0F766E,
    0xFF4F5BD5,
    0xFFB7791F,
    0xFF7C3AED,
    0xFFC2185B,
    0xFF1E7F48,
    0xFFD6455B,
    0xFF8A5A2B,
  ];
}
