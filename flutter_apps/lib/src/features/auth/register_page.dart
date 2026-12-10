import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:flutter_apps/src/features/auth/otp_page.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/location_service.dart';
import 'package:flutter_apps/src/services/meta_app_events_service.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';
import 'package:flutter_apps/src/shared/utils/validators.dart';
import 'package:flutter_apps/src/shared/widgets/app_button.dart';
import 'package:flutter_apps/src/shared/widgets/app_text_field.dart';
import 'package:flutter_apps/src/shared/widgets/auth_shell.dart';
import 'package:flutter_apps/src/shared/widgets/auth_switch.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController(text: 'Dhaka, Bangladesh');
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _referralCode = TextEditingController();
  final _api = AuthApi();
  GeoLocation _location = GeoLocation.fallback();
  bool _loading = false;
  bool _detectingLocation = true;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    _password.dispose();
    _confirm.dispose();
    _referralCode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final result = await _api.register(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      countryName: _location.countryName,
      countryCode: _location.dialCode,
      countryFlag: _location.flag,
      password: _password.text,
      passwordConfirmation: _confirm.text,
      referralCode: _referralCode.text.trim(),
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
      unawaited(MetaAppEventsService.instance.logRegistrationSubmitted(method: 'email'));
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpPage(
            email: _email.text.trim(),
            purpose: OtpPurpose.registration,
          ),
        ),
      );
    } else {
      showAppMessage(context, result.message);
    }
  }

  Future<void> _detectLocation() async {
    final location = await const LocationService().detect();
    if (!mounted) return;
    setState(() {
      _location = location;
      _detectingLocation = false;
      if (_address.text.trim().isEmpty || _address.text.trim() == 'Dhaka, Bangladesh') {
        _address.text = location.addressHint;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Create Account',
      subtitle: 'Register your mobile app account securely.',
      footer: AuthSwitch(
        text: 'Already have an account?',
        action: 'Sign in',
        onTap: () => Navigator.of(context).pop(),
      ),
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                controller: _name,
                label: 'Full Name',
                hint: 'Your name',
                validator: requiredField,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _email,
                label: 'Email Address',
                hint: 'you@example.com',
                keyboardType: TextInputType.emailAddress,
                validator: requiredEmail,
              ),
              const SizedBox(height: 14),
              _CountryBadge(
                location: _location,
                loading: _detectingLocation,
                onRefresh: _detectLocation,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _phone,
                label: 'Phone Number',
                hint: '${_location.dialCode} 1XXX-XXXXXX',
                keyboardType: TextInputType.phone,
                validator: requiredField,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _address,
                label: 'Address',
                hint: 'House, Road, City',
                validator: requiredField,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _password,
                label: 'Password',
                hint: 'Enter password',
                obscureText: _obscure,
                validator: strongPassword,
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _confirm,
                label: 'Confirm Password',
                hint: 'Repeat password',
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Confirm your password';
                  }
                  if (value != _password.text) return 'Passwords do not match';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _referralCode,
                label: 'Referral Code (Optional)',
                hint: 'Enter invite code',
              ),
              const SizedBox(height: 20),
              AppButton(
                label: 'Send OTP',
                icon: Icons.mark_email_read_rounded,
                loading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CountryBadge extends StatelessWidget {
  const _CountryBadge({
    required this.location,
    required this.loading,
    required this.onRefresh,
  });

  final GeoLocation location;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.financeSurfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.financeLine),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.financeLine),
            ),
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(location.flag, style: const TextStyle(fontSize: 23)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loading ? 'Detecting country...' : location.countryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  loading
                      ? 'Using your network IP'
                      : 'Country code ${location.dialCode} • ${location.countryCode}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.financeMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: loading ? null : onRefresh,
            icon: const Icon(Icons.refresh_rounded),
            color: AppColors.financePrimary,
            tooltip: 'Refresh country',
          ),
        ],
      ),
    );
  }
}
