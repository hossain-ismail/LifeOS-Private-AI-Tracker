import 'package:flutter/services.dart';

import 'device_profile.dart';

/// Reads how much memory and free storage the phone has.
abstract class DeviceProfileSource {
  /// Returns `null` when the phone cannot tell us; callers then say so
  /// instead of blocking the user.
  Future<DeviceProfile?> read();
}

/// Asks the Android side through a small method channel (no permission).
class PlatformDeviceProfileSource implements DeviceProfileSource {
  PlatformDeviceProfileSource({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.codenestify.lifeos/device');

  final MethodChannel _channel;

  @override
  Future<DeviceProfile?> read() async {
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('profile');
      final ram = map?['totalRamBytes'];
      final free = map?['freeStorageBytes'];
      if (ram is! int || free is! int || ram <= 0 || free < 0) return null;
      return DeviceProfile(totalRamBytes: ram, freeStorageBytes: free);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
