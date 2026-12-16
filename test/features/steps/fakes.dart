import 'dart:async';

import 'package:lifeos/features/steps/domain/step_source.dart';

class FakeStepSource implements StepSource {
  FakeStepSource({this.allow = true, this.isGranted = true});

  /// What the user answers when asked.
  bool allow;
  bool isGranted;
  int asked = 0;

  var _events = StreamController<int>.broadcast(sync: true);

  bool get listened => _events.hasListener;

  void emit(int counter) => _events.add(counter);

  void fail() {
    _events.addError(StateError('no sensor'));
    _events = StreamController<int>.broadcast(sync: true);
  }

  @override
  Future<bool> granted() async => isGranted;

  @override
  Future<bool> request() async {
    asked++;
    return allow;
  }

  @override
  Stream<int> counts() => _events.stream;
}
