import 'dart:async';

import 'package:get/get.dart';

import '../../../shared/time/user_clock.dart';
import '../../settings/domain/week_start.dart';
import '../../profile/domain/currency.dart';
import '../../profile/domain/timezone_service.dart';
import '../../profile/domain/user_profile.dart';

/// The user's time zone and currency, kept up to date from the profile. The
/// money screens ask it what "today" and "this month" mean. Until the profile
/// arrives it uses the defaults, so a screen never waits.
class UserContext extends GetxService {
  UserContext({
    required Stream<UserProfile?> profile,
    required Stream<int> weekStart,
    required TimezoneService zones,
    DateTime Function()? now,
  }) : _profile = profile,
       _weekStart = weekStart,
       _zones = zones,
       _now = now,
       clock = UserClock(zones, defaultTimezoneId, now: now).obs;

  final Stream<UserProfile?> _profile;
  final Stream<int> _weekStart;
  StreamSubscription<int>? _weekSubscription;
  final TimezoneService _zones;
  final DateTime Function()? _now;
  StreamSubscription<UserProfile?>? _subscription;

  /// What today and this month mean. Replaced when the time zone changes.
  final Rx<UserClock> clock;

  /// The first day of the week the user chose (`DateTime.weekday`, Saturday
  /// unless changed).
  final RxInt weekStart = WeekStart.defaultDay.obs;

  /// The saved profile; null until it has been read.
  final Rxn<UserProfile> saved = Rxn<UserProfile>();

  /// The currency of the user's profile.
  final Rx<Currency> currency = Currencies.defaultCurrency.obs;

  @override
  void onInit() {
    super.onInit();
    _weekSubscription = _weekStart.listen((day) => weekStart.value = day);
    _subscription = _profile.listen((profile) {
      if (profile == null) return;
      saved.value = profile;
      currency.value = profile.currency;
      if (profile.timezoneId != clock.value.timezoneId) {
        clock.value = UserClock(_zones, profile.timezoneId, now: _now);
      }
    });
  }

  @override
  void onClose() {
    _subscription?.cancel();
    _weekSubscription?.cancel();
    super.onClose();
  }
}
