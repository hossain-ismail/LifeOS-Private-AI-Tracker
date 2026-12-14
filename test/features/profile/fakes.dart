import 'dart:async';

import 'package:lifeos/features/profile/domain/timezone_service.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/profile/domain/user_profile_repository.dart';

/// Remembers the last saved profile in memory.
class FakeProfileRepository implements UserProfileRepository {
  FakeProfileRepository([this.saved]);

  UserProfile? saved;
  int saveCalls = 0;
  final _changes = StreamController<UserProfile?>.broadcast();

  @override
  Future<UserProfile?> get() async => saved;

  @override
  Stream<UserProfile?> watch() async* {
    yield saved;
    yield* _changes.stream;
  }

  @override
  Future<void> save(UserProfile profile) async {
    saveCalls++;
    saved = profile;
    _changes.add(profile);
  }
}

/// A small, fixed list of zones.
class FakeTimezones implements TimezoneService {
  FakeTimezones([this.known = const {'Asia/Dhaka', 'Asia/Kolkata'}]);

  final Set<String> known;

  @override
  List<String> get ids => known.toList()..sort();

  @override
  bool isValid(String id) => known.contains(id);

  @override
  Duration offsetAt(String id, DateTime utc) => const Duration(hours: 6);

  @override
  DateTime toWallClock(String id, DateTime utc) =>
      utc.toUtc().add(const Duration(hours: 6));

  @override
  DateTime fromWallClock(String id, DateTime wall) => DateTime.utc(
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
  ).subtract(const Duration(hours: 6));
}
