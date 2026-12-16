import 'dart:io';

import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/step_source.dart';

class PlatformStepSource implements StepSource {
  Permission get _permission =>
      Platform.isIOS ? Permission.sensors : Permission.activityRecognition;

  @override
  Future<bool> granted() => _permission.isGranted;

  @override
  Future<bool> request() async => (await _permission.request()).isGranted;

  @override
  Stream<int> counts() => Pedometer.stepCountStream.map((e) => e.steps);
}
