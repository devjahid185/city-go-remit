import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:flutter_apps/src/features/auth/verification_page.dart';
import 'package:flutter_apps/src/shared/utils/validators.dart';
import 'package:flutter_apps/src/shared/widgets/app_button.dart';
import 'package:flutter_apps/src/shared/widgets/app_text_field.dart';
import 'package:flutter_apps/src/shared/widgets/info_card.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    required this.location,
    required this.source,
    this.email,
    super.key,
  });

  final GeoLocation location;
  final String source;
  final String? email;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _dob = TextEditingController();
  final _fatherName = TextEditingController();
  final _motherName = TextEditingController();
  final _phone = TextEditingController();
  late final TextEditingController _address;
  late final TextEditingController _countryCode;
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _referralCode = TextEditingController();
  String? _documentName;
  List<int>? _documentBytes;
  int _step = 0;

  static const Color _primaryColor = AppColors.primary;
  static const Color _textColor = AppColors.ink;

  static const _stepTitles = [
    'Confirm your email',
    'Personal Details',
    'Family Details',
    'Phone & Address',
    'Identity Document',
    'Secure your account',
  ];

  bool get _isLastStep => _step == _stepTitles.length - 1;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.email ?? '');
    _address = TextEditingController(text: widget.location.addressHint);
    _countryCode = TextEditingController(text: widget.location.dialCode);
  }

  @override
  void dispose() {
    _email.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _dob.dispose();
    _fatherName.dispose();
    _motherName.dispose();
    _phone.dispose();
    _address.dispose();
    _countryCode.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _referralCode.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primaryColor,
              onPrimary: Colors.white,
              onSurface: _textColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    _dob.text =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
  }

  Future<void> _selectDocument() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Select Document Type',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 16),
              AppPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const AppIconBox(
                        icon: Icons.book_rounded,
                        color: AppColors.brand,
                        iconColor: Colors.white,
                        size: 40,
                      ),
                      title: const Text(
                        'Passport',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pop(context, 'Passport document'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const AppIconBox(
                        icon: Icons.badge_rounded,
                        color: AppColors.brand,
                        iconColor: Colors.white,
                        size: 40,
                      ),
                      title: const Text(
                        'Government ID',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          Navigator.pop(context, 'Government ID document'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;

    final picked = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'webp'],
      withData: true,
    );
    final file = picked?.files.single;
    if (file == null || file.bytes == null) return;

    setState(() {
      _documentName = '$selected: ${file.name}';
      _documentBytes = file.bytes;
    });
  }

  void _nextStep() {
    if (!_formKey.currentState!.validate()) return;

    if (_step == 4 && _documentName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload a passport or government document.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!_isLastStep) {
      setState(() => _step += 1);
      return;
    }

    _submit();
  }

  void _previousStep() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step -= 1);
  }

  void _submit() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VerificationPage(
          email: _email.text.trim(),
          firstName: _firstName.text.trim(),
          lastName: _lastName.text.trim(),
          dateOfBirth: _dob.text.trim(),
          fatherName: _fatherName.text.trim(),
          motherName: _motherName.text.trim(),
          phone: _phone.text.trim(),
          address: _address.text.trim(),
          location: widget.location,
          documentName: _documentName!,
          documentBytes: _documentBytes,
          password: _password.text,
          referralCode: _referralCode.text.trim(),
          source: widget.source,
        ),
      ),
    );
  }

  String get _subtitleForStep {
    return switch (_step) {
      0 => 'We will use this email for sign-in and important account updates.',
      1 => 'Tell us your legal name and date of birth.',
      2 => 'Add parent information for identity verification.',
      3 => 'Your country code is fixed from IP location.',
      4 => 'Upload a clear document to complete KYC.',
      _ => 'Create a password for secure login.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(title: 'TrustRemit', onBack: _previousStep),
          Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Step masthead
                    Container(
                      color: AppColors.primary,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StepProgress(
                            currentStep: _step,
                            totalSteps: _stepTitles.length,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _stepTitles[_step],
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _subtitleForStep,
                            style: const TextStyle(
                              fontSize: 15,
                              color: Colors.white,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_step == 0 || _step == 3) ...[
                            InfoCard(
                              icon: Icons.public_rounded,
                              title:
                                  '${widget.location.flag} ${widget.location.countryName}',
                              body:
                                  'Country code fixed as ${widget.location.dialCode}',
                            ),
                            const SizedBox(height: 20),
                          ],
                          Form(
                            key: _formKey,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              transitionBuilder:
                                  (Widget child, Animation<double> animation) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    );
                                  },
                              child: KeyedSubtree(
                                key: ValueKey(_step),
                                child: _buildStepContent(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Row(
                            children: [
                              SizedBox(
                                height: 56,
                                child: OutlinedButton(
                                  onPressed: _previousStep,
                                  child: Text(_step == 0 ? 'Cancel' : 'Back'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: AppButton(
                                  label: _isLastStep ? 'Submit' : 'Continue',
                                  onPressed: _nextStep,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    return switch (_step) {
      0 => _EmailStep(email: _email, source: widget.source),
      1 => _PersonalStep(
        firstName: _firstName,
        lastName: _lastName,
        dob: _dob,
        pickDate: _pickDate,
      ),
      2 => _FamilyStep(fatherName: _fatherName, motherName: _motherName),
      3 => _ContactStep(
        countryCode: _countryCode,
        phone: _phone,
        address: _address,
        dialCode: widget.location.dialCode,
      ),
      4 => _DocumentStep(
        documentName: _documentName,
        documentBytes: _documentBytes,
        onTap: _selectDocument,
      ),
      _ => _PasswordStep(
        password: _password,
        confirmPassword: _confirmPassword,
        referralCode: _referralCode,
      ),
    };
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final progress = (currentStep + 1) / totalSteps;
    const style = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      fontSize: 14,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Step ${currentStep + 1} of $totalSteps',
                style: style,
              ),
            ),
            Text('${(progress * 100).round()}%', style: style),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < totalSteps; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 6,
                  color: i <= currentStep
                      ? Colors.white
                      : AppColors.primaryDeep,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _EmailStep extends StatelessWidget {
  const _EmailStep({required this.email, required this.source});

  final TextEditingController email;
  final String source;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: email,
      label: source == 'google' ? 'Google Email' : 'Email Address',
      hint: 'your@gmail.com',
      prefixIcon: Icons.mail_outline_rounded,
      keyboardType: TextInputType.emailAddress,
      validator: requiredEmail,
    );
  }
}

class _PersonalStep extends StatelessWidget {
  const _PersonalStep({
    required this.firstName,
    required this.lastName,
    required this.dob,
    required this.pickDate,
  });

  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController dob;
  final VoidCallback pickDate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTextField(
          controller: firstName,
          label: 'Legal First Name',
          hint: 'As per your ID',
          prefixIcon: Icons.person_outline_rounded,
          validator: requiredField,
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: lastName,
          label: 'Legal Last Name',
          hint: 'As per your ID',
          prefixIcon: Icons.person_outline_rounded,
          validator: requiredField,
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: dob,
          label: 'Date of Birth',
          hint: 'YYYY-MM-DD',
          prefixIcon: Icons.cake_outlined,
          readOnly: true,
          onTap: pickDate,
          validator: requiredField,
          suffix: IconButton(
            onPressed: pickDate,
            icon: Icon(
              Icons.calendar_today_outlined,
              color: AppColors.brand,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

class _FamilyStep extends StatelessWidget {
  const _FamilyStep({required this.fatherName, required this.motherName});

  final TextEditingController fatherName;
  final TextEditingController motherName;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTextField(
          controller: fatherName,
          label: "Father's Full Name",
          hint: 'Enter full name',
          prefixIcon: Icons.person_outline_rounded,
          validator: requiredField,
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: motherName,
          label: "Mother's Full Name",
          hint: 'Enter full name',
          prefixIcon: Icons.person_outline_rounded,
          validator: requiredField,
        ),
      ],
    );
  }
}

class _ContactStep extends StatelessWidget {
  const _ContactStep({
    required this.countryCode,
    required this.phone,
    required this.address,
    required this.dialCode,
  });

  final TextEditingController countryCode;
  final TextEditingController phone;
  final TextEditingController address;
  final String dialCode;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: AppTextField(
                controller: countryCode,
                label: 'Code',
                hint: dialCode,
                readOnly: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AppTextField(
                controller: phone,
                label: 'Phone Number',
                hint: '0000 000 000',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: requiredField,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: address,
          label: 'Residential Address',
          hint: 'House, Street, City',
          prefixIcon: Icons.location_on_outlined,
          validator: requiredField,
        ),
      ],
    );
  }
}

class _DocumentStep extends StatelessWidget {
  const _DocumentStep({
    required this.documentName,
    required this.documentBytes,
    required this.onTap,
  });

  final String? documentName;
  final List<int>? documentBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DocumentTile(
          documentName: documentName,
          documentBytes: documentBytes,
          onTap: onTap,
        ),
        const SizedBox(height: 16),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.security_rounded, color: AppColors.brand, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Your data is securely encrypted and only used for identity verification.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PasswordStep extends StatelessWidget {
  const _PasswordStep({
    required this.password,
    required this.confirmPassword,
    required this.referralCode,
  });

  final TextEditingController password;
  final TextEditingController confirmPassword;
  final TextEditingController referralCode;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTextField(
          controller: password,
          label: 'Create Password',
          hint: 'Enter password',
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: true,
          validator: strongPassword,
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: confirmPassword,
          label: 'Confirm Password',
          hint: 'Repeat password',
          prefixIcon: Icons.lock_reset_rounded,
          obscureText: true,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password';
            }
            if (value != password.text) return 'Passwords do not match';
            return null;
          },
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: referralCode,
          label: 'Referral Code (Optional)',
          hint: 'Enter invite code if you have one',
          prefixIcon: Icons.card_giftcard_outlined,
        ),
      ],
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({
    required this.documentName,
    required this.documentBytes,
    required this.onTap,
  });

  final String? documentName;
  final List<int>? documentBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasDocument = documentName != null;
    final isImage = _isPreviewableImage(documentName);

    return AppPanel(
      padding: EdgeInsets.zero,
      borderColor: hasDocument ? AppColors.success : AppColors.brand,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasDocument)
              Container(
                height: 150,
                color: AppColors.paper,
                child: isImage && documentBytes != null
                    ? Image.memory(
                        Uint8List.fromList(documentBytes!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.picture_as_pdf_rounded,
                            color: AppColors.primary,
                            size: 38,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Document preview ready',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AppIconBox(
                    icon: hasDocument
                        ? Icons.check_rounded
                        : Icons.cloud_upload_outlined,
                    color: hasDocument ? AppColors.success : AppColors.brand,
                    iconColor: Colors.white,
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasDocument
                              ? 'Document Selected'
                              : 'Upload ID Document',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: hasDocument
                                ? AppColors.success
                                : AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          documentName ?? 'Tap to select Passport or Govt ID',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.edit_rounded,
                    color: AppColors.brand,
                    size: 20,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isPreviewableImage(String? value) {
    final lower = value?.toLowerCase() ?? '';
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
  }
}
