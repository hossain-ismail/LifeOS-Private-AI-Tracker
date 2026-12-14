import 'package:lifeos/app/startup/app_startup.dart';

/// A startup whose work is supplied by the test.
class FakeStartup extends AppStartup {
  FakeStartup(this.onRun, {this.onErase});

  final Future<void> Function() onRun;
  final Future<void> Function()? onErase;

  @override
  Future<void> run() => onRun();

  @override
  Future<void> eraseDatabase() => (onErase ?? () async {})();
}
