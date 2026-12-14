import 'package:get/get.dart';

import '../../features/profile/presentation/profile_setup_page.dart';
import '../bindings/profile_setup_binding.dart';
import '../bindings/shell_binding.dart';
import '../bindings/splash_binding.dart';
import '../shell/shell_page.dart';
import '../splash/splash_page.dart';
import 'app_routes.dart';

abstract class AppPages {
  static final List<GetPage<dynamic>> pages = [
    GetPage<void>(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
      binding: SplashBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.profileSetup,
      page: () => const ProfileSetupPage(),
      binding: ProfileSetupBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.shell,
      page: () => const ShellPage(),
      binding: ShellBinding(),
    ),
  ];
}
