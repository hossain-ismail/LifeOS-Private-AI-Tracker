import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/app_lock/domain/app_lock_service.dart';
import 'package:lifeos/features/app_lock/domain/pin_hasher.dart';

import '../../support/in_memory_secure_key_store.dart';

void main() {
  late InMemorySecureKeyStore store;
  late DateTime now;
  late int saltCounter;

  AppLockService service() => AppLockService(
    store: store,
    now: () => now,
    newSalt: () => 'salt${saltCounter++}',
  );

  setUp(() {
    store = InMemorySecureKeyStore();
    now = DateTime(2026, 12, 16, 10);
    saltCounter = 0;
  });

  group('PinHasher', () {
    test(
      'the same PIN and salt give the same hash; another salt or PIN does not',
      () {
        expect(PinHasher.hash('1234', 'a'), PinHasher.hash('1234', 'a'));
        expect(PinHasher.hash('1234', 'a'), isNot(PinHasher.hash('1234', 'b')));
        expect(PinHasher.hash('1234', 'a'), isNot(PinHasher.hash('1235', 'a')));
      },
    );
    test('matches is true only for the right PIN', () {
      final h = PinHasher.hash('4821', 's');
      expect(PinHasher.matches('4821', 's', h), isTrue);
      expect(PinHasher.matches('4822', 's', h), isFalse);
      expect(PinHasher.matches('4821', 'other', h), isFalse);
      expect(PinHasher.matches('4821', 's', 'short'), isFalse);
    });
    test('it is slowed down on purpose, not one plain hash', () {
      final plain = base64Url.encode(
        sha256.convert(utf8.encode('a:1234')).bytes,
      );
      expect(PinHasher.hash('1234', 'a'), isNot(plain));
      expect(PinHasher.rounds, greaterThanOrEqualTo(10000));
    });
    test('a hash changed only at the very end is not accepted', () {
      final h = PinHasher.hash('4821', 's');
      final last = h.endsWith('A') ? 'B' : 'A';
      expect(PinHasher.matches('4821', 's', h), isTrue);
      expect(
        PinHasher.matches('4821', 's', h.substring(0, h.length - 1) + last),
        isFalse,
      );
    });
    test('new salts are random and different', () {
      expect(PinHasher.newSalt(), isNot(PinHasher.newSalt()));
      expect(PinHasher.newSalt().length, greaterThan(10));
    });
  });

  group('setting the PIN', () {
    test('there is no lock until a PIN is set', () async {
      expect(await service().isEnabled(), isFalse);
      await service().setPin('1234');
      expect(await service().isEnabled(), isTrue);
    });
    test('only 4 digits are accepted', () async {
      for (final bad in ['', '123', '12345', 'abcd', '12a4', '12 4', '١٢٣٤']) {
        await expectLater(
          service().setPin(bad),
          throwsA(isA<PinException>()),
          reason: bad,
        );
      }
      expect(await service().isEnabled(), isFalse);
    });
    test('the PIN itself is never stored', () async {
      await service().setPin('7391');
      expect(store.values.values.any((v) => v.contains('7391')), isFalse);
      expect(store.values.keys, containsAll(['applock.hash', 'applock.salt']));
    });
    test('changing the PIN replaces it and clears wrong tries', () async {
      await service().setPin('1111');
      await service().verify('0000');
      await service().setPin('2222');
      expect((await service().verify('1111')).check, PinCheck.wrong);
      expect((await service().verify('2222')).check, PinCheck.ok);
    });
    test('setting a new PIN gives all the tries back', () async {
      await service().setPin('1111');
      for (var i = 0; i < 4; i++) {
        await service().verify('0000');
      }
      await service().setPin('2222');
      expect((await service().verify('0000')).attemptsLeft, 4);
    });
    test('disable forgets the PIN', () async {
      await service().setPin('1234');
      await service().disable();
      expect(await service().isEnabled(), isFalse);
      expect(store.values, isEmpty);
    });
  });

  group('checking the PIN', () {
    setUp(() async => service().setPin('1234'));

    test('the right PIN opens', () async {
      expect((await service().verify('1234')).check, PinCheck.ok);
    });
    test('a wrong PIN says how many tries are left', () async {
      final r = await service().verify('0000');
      expect(r.check, PinCheck.wrong);
      expect(r.attemptsLeft, 4);
      expect((await service().verify('0001')).attemptsLeft, 3);
    });
    test('a PIN of the wrong shape is wrong, not an error', () async {
      expect((await service().verify('12')).check, PinCheck.wrong);
      expect((await service().verify('abcd')).check, PinCheck.wrong);
    });
    test('the fifth wrong try starts a 30 second wait', () async {
      for (var i = 0; i < 4; i++) {
        expect((await service().verify('0000')).check, PinCheck.wrong);
      }
      final r = await service().verify('0000');
      expect(r.check, PinCheck.lockedOut);
      expect(r.lockedFor, const Duration(seconds: 30));
    });
    test('during the wait even the right PIN is refused', () async {
      for (var i = 0; i < 5; i++) {
        await service().verify('0000');
      }
      now = now.add(const Duration(seconds: 10));
      final r = await service().verify('1234');
      expect(r.check, PinCheck.lockedOut);
      expect(r.lockedFor, const Duration(seconds: 20));
    });
    test('after the wait the right PIN opens again', () async {
      for (var i = 0; i < 5; i++) {
        await service().verify('0000');
      }
      now = now.add(const Duration(seconds: 31));
      expect((await service().verify('1234')).check, PinCheck.ok);
      expect(await service().waitLeft(), isNull);
    });
    test('another wrong try after the wait doubles it', () async {
      for (var i = 0; i < 5; i++) {
        await service().verify('0000');
      }
      now = now.add(const Duration(seconds: 31));
      final r = await service().verify('0000');
      expect(r.lockedFor, const Duration(seconds: 60));
      now = now.add(const Duration(seconds: 61));
      expect(
        (await service().verify('0000')).lockedFor,
        const Duration(seconds: 120),
      );
    });
    test('the wait never passes 15 minutes', () async {
      for (var i = 0; i < 5; i++) {
        await service().verify('0000');
      }
      Duration? last;
      for (var i = 0; i < 12; i++) {
        now = now.add(const Duration(hours: 1));
        last = (await service().verify('0000')).lockedFor;
      }
      expect(last, const Duration(minutes: 15));
    });
    test('a right PIN clears the wrong tries', () async {
      await service().verify('0000');
      await service().verify('0000');
      await service().verify('1234');
      expect((await service().verify('0000')).attemptsLeft, 4);
    });
    test('wrong tries and the wait survive a restart of the app', () async {
      for (var i = 0; i < 5; i++) {
        await service().verify('0000');
      }
      final fresh = service();
      expect(await fresh.waitLeft(), const Duration(seconds: 30));
      expect((await fresh.verify('1234')).check, PinCheck.lockedOut);
    });
    test('without a PIN set there is nothing to refuse', () async {
      await service().disable();
      expect((await service().verify('9999')).check, PinCheck.ok);
    });
  });
}
