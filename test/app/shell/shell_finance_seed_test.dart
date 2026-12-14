import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/shell/shell_controller.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';

void main() {
  UserProfile profile({Currency? currency}) =>
      UserProfile.defaults().copyWith(currency: currency);

  test(
    'the starting finance data is prepared once, with the profile',
    () async {
      final controller = StreamController<UserProfile?>();
      final calls = <UserProfile>[];
      final shell = ShellController(
        profile: controller.stream,
        prepareFinance: (p) async => calls.add(p),
      )..onInit();
      addTearDown(shell.onClose);

      controller.add(profile(currency: Currencies.byCode('USD')));
      await Future<void>.delayed(Duration.zero);
      controller.add(profile()); // the user changes a setting later
      await Future<void>.delayed(Duration.zero);

      expect(calls, hasLength(1));
      expect(calls.single.currency.code, 'USD');
    },
  );

  test('nothing is prepared when there is no profile yet', () async {
    final controller = StreamController<UserProfile?>();
    var calls = 0;
    final shell = ShellController(
      profile: controller.stream,
      prepareFinance: (p) async => calls++,
    )..onInit();
    addTearDown(shell.onClose);

    controller.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(calls, 0);
  });

  test(
    'if preparing fails, it is tried again at the next profile change',
    () async {
      final controller = StreamController<UserProfile?>();
      var calls = 0;
      final shell = ShellController(
        profile: controller.stream,
        prepareFinance: (p) async {
          calls++;
          if (calls == 1) throw StateError('database busy');
        },
      )..onInit();
      addTearDown(shell.onClose);

      controller.add(profile());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(calls, 1);
      expect(shell.ready.value, isTrue, reason: 'the app still opens');

      controller.add(profile());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(calls, 2);
    },
  );

  test('the shell works without a finance hook', () async {
    final controller = StreamController<UserProfile?>();
    final shell = ShellController(profile: controller.stream)..onInit();
    addTearDown(shell.onClose);
    controller.add(profile());
    await Future<void>.delayed(Duration.zero);
    expect(shell.ready.value, isTrue);
  });
}
