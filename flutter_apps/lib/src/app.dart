import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_navigator.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/features/auth/splash_page.dart';
import 'package:flutter_apps/src/services/in_app_update_service.dart';

class TrustRemitApp extends StatefulWidget {
  const TrustRemitApp({super.key});

  @override
  State<TrustRemitApp> createState() => _TrustRemitAppState();
}

class _TrustRemitAppState extends State<TrustRemitApp> {
  @override
  void initState() {
    super.initState();
    AppLanguageController.load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      InAppUpdateService.instance.checkForUpdate();
    });
  }

  @override
  void dispose() {
    InAppUpdateService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: AppLanguageController.notifier,
      builder: (context, language, child) {
        return MaterialApp(
          navigatorKey: AppNavigator.key,
          debugShowCheckedModeBanner: false,
          title: AppText.t('app_title'),
          theme: AppTheme.light(),
          home: const SplashPage(),
        );
      },
    );
  }
}
