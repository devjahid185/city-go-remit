import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/auth_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/features/auth/account_blocked_page.dart';
import 'package:flutter_apps/src/features/auth/intro_onboarding_page.dart';
import 'package:flutter_apps/src/features/auth/login_page.dart';
import 'package:flutter_apps/src/features/auth/maintenance_page.dart';
import 'package:flutter_apps/src/features/home/home_page.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/location_service.dart';
import 'package:flutter_apps/src/services/push_notification_service.dart';
import 'package:flutter_apps/src/services/session_store.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  final _api = AuthApi();

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final session = await const SessionStore().load();
    final settingsResult = await _api.appSettings();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    if (_maintenanceEnabled(settingsResult.data)) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MaintenancePage()),
      );
      return;
    }

    if (session.loggedIn) {
      final profileResult = await _api.profile(email: session.userEmail);
      if (!mounted) return;

      if (_accountBanned(profileResult.data)) {
        await const SessionStore().signOut();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AccountBlockedPage()),
        );
        return;
      }

      await PushNotificationService.instance.registerSavedUserToken();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => HomePage(name: session.userName)),
      );
      return;
    }

    final location = await const LocationService().detect();
    if (!mounted) return;

    if (session.onboardingSeen) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LoginPage(location: location)),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => IntroOnboardingPage(location: location),
      ),
    );
  }

  bool _maintenanceEnabled(Map<String, dynamic> data) {
    final settings = data['settings'] as Map<String, dynamic>? ?? {};
    return settings['maintenance_mode'] == true;
  }

  bool _accountBanned(Map<String, dynamic> data) {
    final user = data['user'] as Map<String, dynamic>? ?? {};
    return data['account_banned'] == true || user['status'] == 'banned';
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(
              child: SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 20, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppLogoMark(size: 72),
                        SizedBox(height: 28),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'TrustRemit',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 56,
                              fontWeight: FontWeight.w700,
                              height: 1.05,
                              letterSpacing: -1,
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Preparing your secure finance workspace...',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const LinearProgressIndicator(
              minHeight: 6,
              color: Colors.white,
              backgroundColor: AppColors.primaryDeep,
            ),
            Container(
              color: AppColors.brand,
              child: const SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Bank-grade encrypted security',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.onBrandMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
