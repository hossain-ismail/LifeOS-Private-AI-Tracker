import 'package:get/get.dart';
import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

class LifeOSApp extends StatelessWidget {
  const LifeOSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'LifeOS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      // Temporary home. Replaced by the bottom navigation shell in step 4.
      home: const Scaffold(body: Center(child: Text('LifeOS'))),
    );
  }
}
