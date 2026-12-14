import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/services/app_runtime_settings.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';
import 'package:flutter_apps/src/shared/widgets/app_button.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/shared/widgets/app_text_field.dart';

class MobileRechargePage extends StatefulWidget {
  const MobileRechargePage({super.key});

  @override
  State<MobileRechargePage> createState() => _MobileRechargePageState();
}

class _MobileRechargePageState extends State<MobileRechargePage> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _amount = TextEditingController();
  final _otp = TextEditingController();
  final _api = AuthApi();
  AppSession? _session;
  List<dynamic> _beneficiaries = [];
  bool _loading = false;
  bool _otpSent = false;
  double _charge = 0;
  double _total = 0;

  static const _amounts = ['20', '50', '100', '200', '500', '1000'];

  String? get _operator => _detectOperator(_phone.text);

  @override
  void initState() {
    super.initState();
    _phone.addListener(_dropStaleQuote);
    _amount.addListener(_dropStaleQuote);
    _phone.addListener(() => setState(() {}));
    _loadSession();
  }

  Future<void> _loadSession() async {
    await AppRuntimeSettings.instance.load();
    final session = await const SessionStore().load();
    if (!mounted) return;
    setState(() {
      _session = session;
    });
    _loadBeneficiaries(session.userEmail);
  }

  Future<void> _loadBeneficiaries(String email) async {
    if (email.trim().isEmpty) return;
    final result = await _api.beneficiaries(email: email, type: 'recharge');
    if (!mounted || !result.ok) return;
    setState(() {
      _beneficiaries = result.data['beneficiaries'] as List<dynamic>? ?? [];
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _amount.dispose();
    _otp.dispose();
    super.dispose();
  }

  /// The values the current OTP, charge and total were quoted for.
  String get _quoteKey =>
      [_operator, _phone.text.trim(), _amount.text.trim()].join('|');
  String _sentKey = '';

  /// Drops the OTP step as soon as any quoted value changes, so an old charge
  /// and total are never shown (or confirmed) against new details.
  void _dropStaleQuote() {
    if (!mounted || !_otpSent || _loading || _sentKey == _quoteKey) return;
    setState(() {
      _otpSent = false;
      _otp.clear();
      _charge = 0;
      _total = 0;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _session?.userEmail ?? '';
    if (email.trim().isEmpty) {
      showAppMessage(context, AppText.t('missing_recharge_email'));
      return;
    }

    final operatorName = _operator;
    if (operatorName == null) {
      showAppMessage(context, AppText.t('invalid_operator_number'));
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final quotedKey = _quoteKey;
    final confirming = _otpSent;

    final result = _otpSent
        ? await _api.confirmMobileRecharge(
            email: email,
            mobileNumber: _onlyDigits(_phone.text),
            operatorName: operatorName,
            amount: _amount.text.trim(),
            otp: _otp.text.trim(),
          )
        : await _api.requestMobileRechargeOtp(
            email: email,
            mobileNumber: _onlyDigits(_phone.text),
            operatorName: operatorName,
            amount: _amount.text.trim(),
          );

    if (!mounted) return;
    setState(() => _loading = false);

    if (!result.ok) {
      showAppMessage(context, result.message);
      return;
    }

    if (!confirming) {
      setState(() {
        _sentKey = quotedKey;
        _otpSent = true;
        _charge = double.tryParse(result.data['charge']?.toString() ?? '') ?? 0;
        _total =
            double.tryParse(result.data['total_amount']?.toString() ?? '') ??
            (double.tryParse(_amount.text.trim()) ?? 0) + _charge;
      });
      showAppMessage(context, AppText.t('otp_sent_message'));
      // Covers anything that changed while the request was in flight.
      _dropStaleQuote();
      return;
    }

    await _refreshSessionBalance();
    await _saveBeneficiary(email, operatorName);
    if (!mounted) return;
    _showSuccessSheet(result.data['recharge'] as Map<String, dynamic>? ?? {});
  }

  Future<void> _saveBeneficiary(String email, String operatorName) async {
    await _api.saveBeneficiary(
      email: email,
      type: 'recharge',
      label: '${_onlyDigits(_phone.text)} Recharge',
      provider: operatorName,
      accountName: '',
      accountNumber: '',
      mobileNumber: _onlyDigits(_phone.text),
      isFavorite: _beneficiaries.isEmpty,
    );
  }

  void _applyBeneficiary(Map<String, dynamic> item) {
    setState(() {
      _phone.text = item['mobile_number']?.toString() ?? '';
      _otpSent = false;
      _otp.clear();
    });
  }

  Future<void> _refreshSessionBalance() async {
    final email = _session?.userEmail ?? '';
    if (email.trim().isEmpty) return;

    final result = await _api.profile(email: email);
    if (!result.ok) return;

    final user = result.data['user'] as Map<String, dynamic>? ?? {};
    final latestBalance = double.tryParse(user['balance']?.toString() ?? '');

    await const SessionStore().saveProfile(
      userName: user['name']?.toString() ?? _session?.userName ?? 'User',
      userEmail: user['email']?.toString() ?? email,
      userPhone: user['phone']?.toString() ?? _session?.userPhone ?? '',
      userAddress: user['address']?.toString() ?? _session?.userAddress ?? '',
      userBalance: latestBalance,
    );
  }

  void _showSuccessSheet(Map<String, dynamic> recharge) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _RechargeSuccessSheet(recharge: recharge),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: AppText.t('recharge_title'),
            bottom: const _RechargeHeader(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                AbsorbPointer(
                  absorbing: _loading,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppTextField(
                                controller: _phone,
                                label: AppText.t('mobile_number'),
                                hint: AppText.t('mobile_number_hint'),
                                keyboardType: TextInputType.phone,
                                validator: _validatePhone,
                              ),
                              _BeneficiaryStrip(
                                items: _beneficiaries,
                                onTap: _applyBeneficiary,
                              ),
                              const SizedBox(height: 10),
                              _OperatorInfo(operatorName: _operator),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppTextField(
                                controller: _amount,
                                label: AppText.t('amount'),
                                hint: AppText.t('amount_hint'),
                                keyboardType: TextInputType.number,
                                validator: _validateAmount,
                              ),
                              for (
                                var start = 0;
                                start < _amounts.length;
                                start += 3
                              ) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    for (var i = start; i < start + 3; i++) ...[
                                      if (i > start) const SizedBox(width: 8),
                                      Expanded(
                                        child: _AmountCell(
                                          label: '৳${_amounts[i]}',
                                          selected: _amount.text == _amounts[i],
                                          onTap: () => setState(
                                            () => _amount.text = _amounts[i],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (_otpSent) ...[
                          const SizedBox(height: 12),
                          AppPanel(
                            child: AppTextField(
                              controller: _otp,
                              label: AppText.t('otp_code'),
                              hint: AppText.t('otp_hint'),
                              keyboardType: TextInputType.number,
                              validator: _validateOtp,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _RechargeChargeSummary(
                            charge: _charge,
                            total: _total,
                          ),
                        ],
                        const SizedBox(height: 20),
                        AppButton(
                          label: _otpSent
                              ? AppText.t('confirm_recharge')
                              : AppText.t('send_otp'),
                          icon: _otpSent
                              ? Icons.verified_rounded
                              : Icons.mark_email_read_rounded,
                          loading: _loading,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _validatePhone(String? value) {
    final phone = _onlyDigits(value ?? '');
    if (phone.length != 11) return AppText.t('invalid_mobile_number');
    if (_detectOperator(phone) == null) {
      return AppText.t('invalid_operator_number');
    }
    return null;
  }

  String? _validateAmount(String? value) {
    final amount = num.tryParse(value?.trim() ?? '');
    if (amount == null) return AppText.t('invalid_amount');
    return AppRuntimeSettings.instance.amountError(
      'mobile_recharge',
      amount.toDouble(),
    );
  }

  String? _validateOtp(String? value) {
    final otp = _onlyDigits(value ?? '');
    if (otp.length != 6) return AppText.t('invalid_otp');
    return null;
  }

  String _onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

  String? _detectOperator(String value) {
    final phone = _onlyDigits(value);
    if (phone.length < 3) return null;
    final prefix = phone.substring(0, 3);
    return switch (prefix) {
      '013' || '017' => 'Grameenphone',
      '014' || '019' => 'Banglalink',
      '015' => 'Teletalk',
      '016' => 'Airtel',
      '018' => 'Robi',
      _ => null,
    };
  }
}

class _RechargeHeader extends StatelessWidget {
  const _RechargeHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppIconBox(
          icon: Icons.phone_iphone_rounded,
          color: AppColors.primary,
          iconColor: Colors.white,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppText.t('recharge_header_title'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                AppText.t('recharge_header_body'),
                style: const TextStyle(
                  color: AppColors.onBrandMuted,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OperatorInfo extends StatelessWidget {
  const _OperatorInfo({required this.operatorName});

  final String? operatorName;

  @override
  Widget build(BuildContext context) {
    final detected = operatorName != null;
    final color = detected ? AppColors.info : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: detected ? AppColors.infoSoft : AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          Icon(
            detected ? Icons.sim_card_rounded : Icons.info_outline_rounded,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              detected
                  ? '${AppText.t('detected_operator')}: $operatorName'
                  : AppText.t('operator_waiting'),
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _BeneficiaryStrip extends StatelessWidget {
  const _BeneficiaryStrip({required this.items, required this.onTap});

  final List<dynamic> items;
  final ValueChanged<Map<String, dynamic>> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (
              var index = 0;
              index < (items.length > 8 ? 8 : items.length);
              index++
            ) ...[
              if (index > 0) const SizedBox(width: 8),
              _chip(items[index] as Map<String, dynamic>),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip(Map<String, dynamic> item) {
    final label =
        item['label']?.toString() ??
        item['mobile_number']?.toString() ??
        'Saved';
    return OutlinedButton.icon(
      onPressed: () => onTap(item),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        side: const BorderSide(color: AppColors.line),
      ),
      icon: const Icon(
        Icons.bookmark_added_rounded,
        size: 16,
        color: AppColors.primary,
      ),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 200),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _AmountCell extends StatelessWidget {
  const _AmountCell({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brand : AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        side: BorderSide(color: selected ? AppColors.brand : AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _RechargeChargeSummary extends StatelessWidget {
  const _RechargeChargeSummary({required this.charge, required this.total});

  final double charge;
  final double total;

  @override
  Widget build(BuildContext context) {
    return TicketCard(
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppText.t('total'),
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            'BDT ${total.toStringAsFixed(2)}',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      stub: Text(
        '${AppText.t('service_charge')}: BDT ${charge.toStringAsFixed(2)}',
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RechargeSuccessSheet extends StatelessWidget {
  const _RechargeSuccessSheet({required this.recharge});

  final Map<String, dynamic> recharge;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const AppPulseIcon(
                    icon: Icons.schedule_rounded,
                    color: AppColors.infoSoft,
                    iconColor: AppColors.info,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppText.t('recharge_successful'),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TicketCard(
                color: AppColors.paper,
                behind: AppColors.surface,
                perforation: AppColors.hint,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                top: _SuccessRow(
                  label: AppText.t('amount'),
                  value: '৳${recharge['amount'] ?? '-'}',
                  large: true,
                ),
                stub: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SuccessRow(
                      label: AppText.t('transaction_id'),
                      value: recharge['transaction_id']?.toString() ?? '-',
                    ),
                    _SuccessRow(
                      label: AppText.t('operator'),
                      value: recharge['operator']?.toString() ?? '-',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: Text(AppText.t('done')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessRow extends StatelessWidget {
  const _SuccessRow({
    required this.label,
    required this.value,
    this.large = false,
  });

  final String label;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: large ? 28 : 15,
              fontWeight: large ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
