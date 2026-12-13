import 'package:get/get.dart';

import '../bindings/shell_binding.dart';
import '../shell/shell_page.dart';
import 'app_routes.dart';

abstract class AppPages {
  static final List<GetPage<dynamic>> pages = [
    GetPage<void>(
      name: AppRoutes.shell,
      page: () => const ShellPage(),
      binding: ShellBinding(),
    ),
  ];
}
