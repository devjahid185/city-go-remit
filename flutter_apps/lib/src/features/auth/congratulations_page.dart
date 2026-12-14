import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/features/auth/login_page.dart';
import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:flutter_apps/src/shared/widgets/app_button.dart';
import 'package:flutter_apps/src/shared/widgets/info_card.dart';

class CongratulationsPage extends StatelessWidget {
  const CongratulationsPage({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      color: AppColors.success,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 48, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppIconBox(
                                icon: Icons.verified_rounded,
                                color: Colors.white,
                                iconColor: AppColors.success,
                                size: 72,
                              ),
                              const SizedBox(height: 32),
                              const Text(
                                'Congratulations!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w700,
                                  height: 1.12,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Your account has been created successfully, $name.',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: const InfoCard(
                        icon: Icons.shield_rounded,
                        title: 'Account Ready',
                        body:
                            'You can now sign in securely using your credentials.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: AppButton(
                  label: 'Continue to Login',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) =>
                            LoginPage(location: GeoLocation.fallback()),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
