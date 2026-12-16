/// What the phone has: total memory and free storage.
class DeviceProfile {
  const DeviceProfile({
    required this.totalRamBytes,
    required this.freeStorageBytes,
  });

  final int totalRamBytes;
  final int freeStorageBytes;
}
