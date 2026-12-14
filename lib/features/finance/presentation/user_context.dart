import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../profile/domain/currency.dart';
import '../../profile/domain/timezone_service.dart';
import '../../profile/domain/user_profile.dart';

/// The user's time zone and currency, kept up to date from the profile. The
/// money screens ask it what "today" and "this month" mean. Until the profile
/// arrives it uses the defaults, so a screen never waits.
class UserContext extends GetxService {
  UserContext({
    required Stream<UserProfile?> profile,
    required TimezoneService zones,
    DateTime Function()? now,
  }) : _profile = profile,
       _zones = zones,
       _now = now,
       clock = UserClock(zones, defaultTimezoneId, now: now).obs;

  final Stream<UserProfile?> _profile;
  final TimezoneService _zones;
  final DateTime Function()? _now;
  StreamSubscription<UserProfile?>? _subscription;

  /// What today and this month mean. Replaced when the time zone changes.
  final Rx<UserClock> clock;

  /// The currency of the user's profile.
  final Rx<Currency> currency = Currencies.defaultCurrency.obs;

  @override
  void onInit() {
    super.onInit();
    _subscription = _profile.listen((profile) {
      if (profile == null) return;
      currency.value = profile.currency;
      if (profile.timezoneId != clock.value.timezoneId) {
        clock.value = UserClock(_zones, profile.timezoneId, now: _now);
      }
    });
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
