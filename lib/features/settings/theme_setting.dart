import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'domain/settings_repository.dart';
import 'domain/theme_choice.dart';

/// Keeps the app in the theme the user chose.
class ThemeSetting extends GetxService {
  ThemeSetting(this._settings);

  final SettingsRepository _settings;
  StreamSubscription<String?>? _subscription;

  final Rx<ThemeChoice> choice = ThemeChoice.system.obs;

  static ThemeMode modeOf(ThemeChoice choice) => switch (choice) {
    ThemeChoice.system => ThemeMode.system,
    ThemeChoice.light => ThemeMode.light,
    ThemeChoice.dark => ThemeMode.dark,
  };

  @override
  void onInit() {
    super.onInit();
    _subscription = _settings.watch(ThemeChoice.settingKey).listen((text) {
      final next = ThemeChoice.parse(text);
      if (next == choice.value) return;
      choice.value = next;
      Get.changeThemeMode(modeOf(next));
    });
  }

  Future<void> choose(ThemeChoice value) =>
      _settings.set(ThemeChoice.settingKey, value.name);

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
