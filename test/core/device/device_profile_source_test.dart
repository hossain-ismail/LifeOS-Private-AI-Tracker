import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/device/device_profile_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.codenestify.lifeos/device');

  void answer(Future<Object?>? Function(MethodCall) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('reads memory and free storage', () async {
    MethodCall? seen;
    answer((call) async {
      seen = call;
      return {'totalRamBytes': 4000000000, 'freeStorageBytes': 12000000000};
    });
    final p = await PlatformDeviceProfileSource().read();
    expect(seen!.method, 'profile');
    expect(p!.totalRamBytes, 4000000000);
    expect(p.freeStorageBytes, 12000000000);
  });

  test('zero free storage is a valid reading', () async {
    answer((_) async => {'totalRamBytes': 3000000000, 'freeStorageBytes': 0});
    expect((await PlatformDeviceProfileSource().read())!.freeStorageBytes, 0);
  });

  test('no plugin on this platform means "cannot tell"', () async {
    expect(await PlatformDeviceProfileSource().read(), isNull);
  });

  test('a platform error means "cannot tell"', () async {
    answer((_) async => throw PlatformException(code: 'x'));
    expect(await PlatformDeviceProfileSource().read(), isNull);
  });

  for (final bad in <String, Object?>{
    'null': null,
    'missing ram': {'freeStorageBytes': 1},
    'missing free': {'totalRamBytes': 1},
    'wrong type': {'totalRamBytes': '4', 'freeStorageBytes': 1},
    'zero ram': {'totalRamBytes': 0, 'freeStorageBytes': 1},
    'negative free': {'totalRamBytes': 1, 'freeStorageBytes': -1},
  }.entries) {
    test('a bad answer (${bad.key}) means "cannot tell"', () async {
      answer((_) async => bad.value);
      expect(await PlatformDeviceProfileSource().read(), isNull);
    });
  }
}
