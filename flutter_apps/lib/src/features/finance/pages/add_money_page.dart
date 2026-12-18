import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/features/finance/pages/payment_webview_page.dart';
import 'package:flutter_apps/src/services/app_runtime_settings.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/location_service.dart';
import 'package:flutter_apps/src/services/meta_app_events_service.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/services/sokher_bazar_payment_api.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';

class AddMoneyPage extends StatefulWidget {
  const AddMoneyPage({super.key});

  @override
  State<AddMoneyPage> createState() => _AddMoneyPageState();
}

class _AddMoneyPageState extends State<AddMoneyPage> {
  final _api = AuthApi();
  final _paymentApi = const SokherBazarPaymentApi();
  final _amount = TextEditingController();
  List<Map<String, dynamic>> _rates = [];
  Map<String, dynamic>? _selectedRate;
  String _countryName = 'Bangladesh';
  bool _loading = true;
  bool _initializing = false;

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final location = await const LocationService().detect();
    final settingsFuture = AppRuntimeSettings.instance.load();
    final result = await _api.exchangeRates();
    await settingsFuture;
    if (!mounted) return;

    final rates = result.ok
        ? List<Map<String, dynamic>>.from(result.data['rates'] as List? ?? [])
        : <Map<String, dynamic>>[];
    Map<String, dynamic>? matchedRate;
    for (final rate in rates) {
      if (rate['country_code']?.toString().toUpperCase() ==
          location.countryCode.toUpperCase()) {
        matchedRate = rate;
        break;
      }
    }

    setState(() {
      _countryName = location.countryName;
      _rates = rates;
      _selectedRate = matchedRate ?? (rates.isNotEmpty ? rates.first : null);
      _loading = false;
    });

    if (!result.ok) showAppMessage(context, result.message);
  }

  double get _inputAmount => double.tryParse(_amount.text.trim()) ?? 0;
  double get _rate =>
      double.tryParse(_selectedRate?['bdt_rate']?.toString() ?? '') ?? 0;
  double get _incentive =>
      double.tryParse(_selectedRate?['incentive_amount']?.toString() ?? '') ??
      0;
  double get _bdtAmount => _inputAmount * _rate;
  double get _incentiveBdt => _inputAmount > 0 ? _inputAmount * _incentive : 0;
  double get _creditBdt => _bdtAmount + _incentiveBdt;
  double get _paymentBdt => _bdtAmount;

  Future<void> _continuePayment() async {
    if (!AppRuntimeSettings.instance.service('add_money').enabled) {
      showAppMessage(context, AppText.t('service_unavailable'));
      return;
    }

    final amountError = AppRuntimeSettings.instance.amountError(
      'add_money',
      _paymentBdt,
    );
    if (amountError != null) {
      showAppMessage(context, amountError);
      return;
    }

    setState(() => _initializing = true);
    final session = await const SessionStore().load();
    final amountText = _paymentBdt.toStringAsFixed(2);
    final result = await _paymentApi.initAddMoney(
      amount: amountText,
      name: session.userName,
      email: session.userEmail,
      phone: session.userPhone,
      address: session.userAddress,
      country: _countryName,
    );
    if (!mounted) return;
    setState(() => _initializing = false);

    if (!result.ok) {
      showAppMessage(context, result.message);
      return;
    }

    final payUrl = result.data['pay_url']?.toString() ?? '';
    final paymentId = result.data['payment_id']?.toString() ?? '';
    final provider = result.data['payment_provider']?.toString() ?? 'gateway';
    final shouldCreditBalance = result.data['should_credit_balance'] == true;
    if (payUrl.isEmpty || paymentId.isEmpty) {
      showAppMessage(context, AppText.t('payment_link_unavailable'));
      return;
    }

    unawaited(
      MetaAppEventsService.instance.logAddMoneyInitiated(
        amount: _paymentBdt,
        currency: 'BDT',
        provider: provider,
      ),
    );

    final paymentCompleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            PaymentWebViewPage(url: payUrl, title: AppText.t('add_money')),
      ),
    );

    if (!mounted || paymentId.isEmpty || paymentCompleted != true) return;
    if (!shouldCreditBalance) {
      Navigator.of(context).pop(false);
      return;
    }

    setState(() => _initializing = true);
    final complete = await _api.completeAddMoney(
      email: session.userEmail,
      amount: amountText,
      paymentId: paymentId,
      paymentUrl: payUrl,
      gateway: provider.startsWith('eps') ? 'eps' : 'ssl_commerz',
      name: session.userName,
      phone: session.userPhone,
      sourceAmount: _inputAmount.toStringAsFixed(2),
      sourceCurrency: _selectedRate?['currency_code']?.toString() ?? '',
    );
    if (!mounted) return;
    setState(() => _initializing = false);

    showAppMessage(context, complete.message);
    final balance = double.tryParse(
      complete.data['user']?['balance']?.toString() ?? '',
    );
    if (complete.ok && balance != null) {
      unawaited(
        MetaAppEventsService.instance.logAddMoneyCompleted(
          amount: _paymentBdt,
          currency: 'BDT',
          provider: provider,
        ),
      );
      await const SessionStore().saveBalance(balance);
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.financeBackground,
      appBar: AppBar(
        backgroundColor: AppColors.financeBackground,
        elevation: 0,
        foregroundColor: AppColors.ink,
        title: Text(
          AppText.t('add_money'),
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.financePrimary,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 120),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_selectedRate == null)
              _EmptyAddMoneyCard(message: AppText.t('exchange_empty'))
            else ...[
              _CountryRateCard(
                rates: _rates,
                selectedRate: _selectedRate!,
                onChanged: (rate) => setState(() => _selectedRate = rate),
              ),
              const SizedBox(height: 14),
              _AmountCard(
                controller: _amount,
                rate: _selectedRate!,
                creditAmount: _creditBdt,
                paymentAmount: _paymentBdt,
                loading: _initializing,
                onContinue: _continuePayment,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CountryRateCard extends StatelessWidget {
  const _CountryRateCard({
    required this.rates,
    required this.selectedRate,
    required this.onChanged,
  });

  final List<Map<String, dynamic>> rates;
  final Map<String, dynamic> selectedRate;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  Widget build(BuildContext context) {
    final currencyCode = selectedRate['currency_code']?.toString() ?? '';
    final bdtRate =
        double.tryParse(selectedRate['bdt_rate']?.toString() ?? '') ?? 0;
    final incentive =
        double.tryParse(selectedRate['incentive_amount']?.toString() ?? '') ??
        0;
    final userRate = bdtRate + incentive;

    String rateLabel(Map<String, dynamic> rate) {
      final code = rate['currency_code']?.toString() ?? '';
      final baseRate = double.tryParse(rate['bdt_rate']?.toString() ?? '') ?? 0;
      final incentiveAmount =
          double.tryParse(rate['incentive_amount']?.toString() ?? '') ?? 0;
      final finalRate = baseRate + incentiveAmount;

      return '1 $code = BDT ${finalRate.toStringAsFixed(finalRate < 10 ? 4 : 2)}';
    }

    String countryFlag(Map<String, dynamic> rate) {
      final provided = rate['country_flag']?.toString().trim() ?? '';
      if (provided.isNotEmpty) return provided;

      final code = rate['country_code']?.toString().trim().toUpperCase() ?? '';
      if (code.length != 2) return '🌐';
      return String.fromCharCodes(
        code.codeUnits.map((character) => character + 127397),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.financePrimary,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.financePrimary.withValues(alpha: .14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Map<String, dynamic>>(
                    value: selectedRate,
                    dropdownColor: AppColors.financePrimary,
                    iconEnabledColor: Colors.white,
                    isExpanded: true,
                    items: [
                      for (final rate in rates)
                        DropdownMenuItem(
                          value: rate,
                          child: Row(
                            children: [
                              Text(
                                countryFlag(rate),
                                style: const TextStyle(fontSize: 24),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${rate['country_name']}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      rateLabel(rate),
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: .78,
                                        ),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    selectedItemBuilder: (context) => [
                      for (final rate in rates)
                        Row(
                          children: [
                            Text(
                              countryFlag(rate),
                              style: const TextStyle(fontSize: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${rate['country_name']} • ${rateLabel(rate)}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                    onChanged: (rate) {
                      if (rate != null) onChanged(rate);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '1 $currencyCode = BDT ${userRate.toStringAsFixed(userRate < 10 ? 4 : 2)}',
              style: const TextStyle(
                color: AppColors.financePrimary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.controller,
    required this.rate,
    required this.creditAmount,
    required this.paymentAmount,
    required this.loading,
    required this.onContinue,
  });

  final TextEditingController controller;
  final Map<String, dynamic> rate;
  final double creditAmount;
  final double paymentAmount;
  final bool loading;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final currencyCode = rate['currency_code']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.financeLine),
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              labelText: AppText.t('you_send'),
              suffixText: currencyCode,
              filled: true,
              fillColor: AppColors.financeSurfaceLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _RealtimeMoneySummary(
            paymentAmount: paymentAmount,
            creditAmount: creditAmount,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: loading ? null : onContinue,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.financePrimary,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              loading ? AppText.t('processing') : AppText.t('continue'),
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _RealtimeMoneySummary extends StatelessWidget {
  const _RealtimeMoneySummary({
    required this.paymentAmount,
    required this.creditAmount,
  });

  final double paymentAmount;
  final double creditAmount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.financeSurfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.financeLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.calculate_outlined,
                  color: AppColors.financePrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                AppText.t('live_calculation'),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CalculationAmountRow(
            icon: Icons.payments_outlined,
            label: AppText.t('amount_to_charge'),
            amount: paymentAmount,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 9),
            child: Divider(height: 1),
          ),
          _CalculationAmountRow(
            icon: Icons.account_balance_wallet_outlined,
            label: AppText.t('balance_to_add'),
            amount: creditAmount,
            emphasized: true,
          ),
        ],
      ),
    );
  }
}

class _CalculationAmountRow extends StatelessWidget {
  const _CalculationAmountRow({
    required this.icon,
    required this.label,
    required this.amount,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final double amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: emphasized ? AppColors.financePrimary : AppColors.surface,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: emphasized ? Colors.white : AppColors.financePrimary,
            size: 20,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.financeMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '৳${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: emphasized ? AppColors.financePrimary : AppColors.ink,
            fontSize: emphasized ? 19 : 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _EmptyAddMoneyCard extends StatelessWidget {
  const _EmptyAddMoneyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.financeLine),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.financeMuted,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
