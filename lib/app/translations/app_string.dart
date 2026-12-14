import 'package:get/get.dart';

/// One piece of text the user can read, in every language of the app.
///
/// Both [en] and [bn] are required, so adding a string without its Bengali
/// is a compile error, not a gap that shows up on a user's phone.
class AppString {
  const AppString(this.key, {required this.en, required this.bn});

  /// Lookup name, for example `splash.footer`. Unique across the app.
  final String key;
  final String en;
  final String bn;

  /// The text in the language the app is using right now.
  String get text => key.tr;

  /// Same, with `@name` markers replaced, e.g. `{'max': '50'}`.
  String withParams(Map<String, String> params) => key.trParams(params);
}
