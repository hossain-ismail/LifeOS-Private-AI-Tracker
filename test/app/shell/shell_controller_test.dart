import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/shell/shell_controller.dart';
import 'package:lifeos/app/shell/shell_tab.dart';

void main() {
  test('starts on Home', () {
    expect(ShellController().currentTab.value, ShellTab.home);
  });

  test('select changes the open tab', () {
    final controller = ShellController();
    controller.select(ShellTab.time);
    expect(controller.currentTab.value, ShellTab.time);
    controller.select(ShellTab.health);
    expect(controller.currentTab.value, ShellTab.health);
  });

  test('tabs are in design order', () {
    expect(ShellTab.values.map((t) => t.title.en), [
      'Home',
      'Money',
      'Time',
      'Health',
    ]);
  });
}
