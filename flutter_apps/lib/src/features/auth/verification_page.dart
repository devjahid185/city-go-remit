import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/features/auth/congratulations_page.dart';
import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';

class VerificationPage extends StatefulWidget {
  const VerificationPage({
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.fatherName,
    required this.motherName,
    required this.phone,
    required this.address,
    required this.location,
    required this.documentName,
    this.documentBytes,
    required this.password,
    required this.referralCode,
    required this.source,
    super.key,
  });

  final String email;
  final String firstName;
  final String lastName;
  final String dateOfBirth;
  final String fatherName;
  final String motherName;
  final String phone;
  final String address;
  final GeoLocation location;
  final String documentName;
  final List<int>? documentBytes;
  final String password;
  final String referralCode;
  final String source;

  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  final _api = AuthApi();

  @override
  void initState() {
    super.initState();
    _verifyAndCreate();
  }

  Future<void> _verifyAndCreate() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    final result = await _api.kycRegister(
      email: widget.email,
      firstName: widget.firstName,
      lastName: widget.lastName,
      dateOfBirth: widget.dateOfBirth,
      fatherName: widget.fatherName,
      motherName: widget.motherName,
      phone: widget.phone,
      address: widget.address,
      countryName: widget.location.countryName,
      countryCode: widget.location.dialCode,
      countryFlag: widget.location.flag,
      documentName: widget.documentName,
      documentBytes: widget.documentBytes == null
          ? null
          : Uint8List.fromList(widget.documentBytes!),
      password: widget.password,
      passwordConfirmation: widget.password,
      source: widget.source,
      referralCode: widget.referralCode,
    );

    if (!mounted) return;
    if (!result.ok) {
      showAppMessage(context, result.message);
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            CongratulationsPage(name: '${widget.firstName} ${widget.lastName}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.brand,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(
              child: SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppIconBox(
                          icon: Icons.manage_search_rounded,
                          color: AppColors.primary,
                          iconColor: Colors.white,
                          size: 64,
                        ),
                        SizedBox(height: 28),
                        Text(
                          'Verifying Information',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 14),
                        Text(
                          'Please wait while we securely review your identity details. This may take a few moments.',
                          style: TextStyle(
                            color: AppColors.onBrandMuted,
                            fontSize: 16,
                            height: 1.45,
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
              color: AppColors.primary,
              backgroundColor: AppColors.brandRaised,
            ),
            Container(
              color: AppColors.surface,
              child: const SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: AppColors.brand,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '256-bit Secure Connection',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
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
