import 'package:flutter/services.dart';

/// Tells whether the phone is on a connection that is not charged by the
/// megabyte (Wi-Fi). Used before a big download.
abstract class NetworkSource {
  /// `true` for Wi-Fi or similar, `false` for mobile data, `null` when the
  /// phone cannot tell us (the caller then does not hold the download back).
  Future<bool?> isUnmetered();
}

/// Asks the Android side through the same small method channel.
class PlatformNetworkSource implements NetworkSource {
  PlatformNetworkSource({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.codenestify.lifeos/device');

  final MethodChannel _channel;

  @override
  Future<bool?> isUnmetered() async {
    try {
      return await _channel.invokeMethod<bool>('unmetered');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
