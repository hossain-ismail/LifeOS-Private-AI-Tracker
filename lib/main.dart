import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'app/startup/app_startup.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The splash screen runs this (opens the database) and shows progress.
  Get.put<AppStartup>(AppStartup());
  runApp(const LifeOSApp());
}
