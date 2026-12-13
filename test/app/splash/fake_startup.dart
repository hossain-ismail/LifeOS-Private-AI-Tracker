import 'package:lifeos/app/startup/app_startup.dart';

/// A startup whose work is supplied by the test.
class FakeStartup extends AppStartup {
  FakeStartup(this.onRun);

  final Future<void> Function() onRun;

  @override
  Future<void> run() => onRun();
}
