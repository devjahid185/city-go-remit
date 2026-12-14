import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/features/auth/otp_page.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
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
  bool _loading = false;
  bool _obscure = true;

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
      password: _password.text,
      passwordConfirmation: _confirm.text,
      referralCode: _referralCode.text.trim(),
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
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

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Create your account',
      subtitle: 'Join TrustRemit and start moving money with confidence.',
      footer: Align(
        alignment: Alignment.centerLeft,
        child: AuthSwitch(
          text: 'Already have an account?',
          action: 'Sign in',
          onTap: () => Navigator.of(context).pop(),
        ),
      ),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _name,
                label: 'Full Name',
                hint: 'Your name',
                prefixIcon: Icons.person_outline_rounded,
                validator: requiredField,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _email,
                label: 'Email Address',
                hint: 'you@example.com',
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: requiredEmail,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _phone,
                label: 'Phone Number',
                hint: '+880 1XXX-XXXXXX',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: requiredField,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _address,
                label: 'Address',
                hint: 'House, Road, City',
                prefixIcon: Icons.location_on_outlined,
                validator: requiredField,
              ),
              const Divider(height: 36),
              AppTextField(
                controller: _password,
                label: 'Password',
                hint: 'Enter password',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: _obscure,
                validator: strongPassword,
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _confirm,
                label: 'Confirm Password',
                hint: 'Repeat password',
                prefixIcon: Icons.lock_reset_rounded,
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Confirm your password';
                  }
                  if (value != _password.text) return 'Passwords do not match';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              AppPanel(
                color: AppColors.paper,
                padding: const EdgeInsets.all(14),
                child: AppTextField(
                  controller: _referralCode,
                  label: 'Referral Code (Optional)',
                  hint: 'Enter invite code',
                  prefixIcon: Icons.card_giftcard_outlined,
                ),
              ),
              const SizedBox(height: 24),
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
