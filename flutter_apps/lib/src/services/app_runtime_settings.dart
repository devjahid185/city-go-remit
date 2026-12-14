import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/services/auth_api.dart';

class AppRuntimeSettings {
  AppRuntimeSettings._();

  static final instance = AppRuntimeSettings._();

  final _api = AuthApi();
  Map<String, ServiceRuntimeSetting> _services = _defaults;
  PaymentGatewayRuntimeSetting _paymentGateway =
      PaymentGatewayRuntimeSetting.defaultValue();

  Future<Map<String, ServiceRuntimeSetting>> load() async {
    final result = await _api.appSettings();
    if (!result.ok) return _services;

    final settings = result.data['settings'] as Map<String, dynamic>? ?? {};
    final services = settings['services'] as Map<String, dynamic>? ?? {};
    _paymentGateway = PaymentGatewayRuntimeSetting.fromJson(
      settings['payment_gateway'] as Map<String, dynamic>? ?? {},
    );
    _services = {
      ..._defaults,
      for (final entry in services.entries)
        entry.key: ServiceRuntimeSetting.fromJson(
          entry.value as Map<String, dynamic>? ?? {},
          fallback: _defaults[entry.key] ?? ServiceRuntimeSetting.defaultValue(),
        ),
    };

    return _services;
  }

  ServiceRuntimeSetting service(String key) {
    return _services[key] ?? ServiceRuntimeSetting.defaultValue();
  }

  PaymentGatewayRuntimeSetting get paymentGateway => _paymentGateway;

  String? amountError(String key, double amount) {
    final setting = service(key);
    if (amount <= 0) return AppText.t('invalid_amount');
    if (amount < setting.minAmount || amount > setting.maxAmount) {
      return AppText.t('amount_limit_message')
          .replaceFirst(':min', setting.minAmount.toStringAsFixed(2))
          .replaceFirst(':max', setting.maxAmount.toStringAsFixed(2));
    }
    return null;
  }

  static const _defaults = {
    'add_money': ServiceRuntimeSetting(minAmount: 10, maxAmount: 500000),
    'mobile_recharge': ServiceRuntimeSetting(minAmount: 10, maxAmount: 50000),
    'bill_payment': ServiceRuntimeSetting(minAmount: 10, maxAmount: 500000),
    'bank_transfer': ServiceRuntimeSetting(minAmount: 100, maxAmount: 500000),
    'wallet_withdrawal': ServiceRuntimeSetting(minAmount: 50, maxAmount: 500000),
  };
}

class PaymentGatewayRuntimeSetting {
  const PaymentGatewayRuntimeSetting({
    required this.defaultGateway,
    required this.sslEnabled,
    required this.epsEnabled,
    required this.epsInitUrl,
    required this.epsSuccessUrl,
    required this.epsFailUrl,
    required this.epsCancelUrl,
  });

  final String defaultGateway;
  final bool sslEnabled;
  final bool epsEnabled;
  final String epsInitUrl;
  final String epsSuccessUrl;
  final String epsFailUrl;
  final String epsCancelUrl;

  bool get hasAnyEnabled => sslEnabled || epsEnabled;

  String get selectedGateway {
    final selected = defaultGateway.trim().toLowerCase();
    if (selected == 'eps' && epsEnabled) return 'eps';
    if (selected == 'ssl' && sslEnabled) return 'ssl';
    if (sslEnabled) return 'ssl';
    if (epsEnabled) return 'eps';
    return selected.isEmpty ? 'ssl' : selected;
  }

  String gatewayForAmount(double paymentAmount) {
    if (paymentAmount >= 5000) {
      return epsEnabled ? 'eps' : '';
    }

    return sslEnabled ? 'ssl' : '';
  }

  factory PaymentGatewayRuntimeSetting.defaultValue() {
    return const PaymentGatewayRuntimeSetting(
      defaultGateway: 'ssl',
      sslEnabled: true,
      epsEnabled: false,
      epsInitUrl: 'https://storegadget.online/epsnext/init',
      epsSuccessUrl: 'https://storegadget.online/epsnext/success',
      epsFailUrl: 'https://storegadget.online/epsnext/fail',
      epsCancelUrl: 'https://storegadget.online/epsnext/cancel',
    );
  }

  factory PaymentGatewayRuntimeSetting.fromJson(Map<String, dynamic> json) {
    final fallback = PaymentGatewayRuntimeSetting.defaultValue();
    return PaymentGatewayRuntimeSetting(
      defaultGateway: json['default_gateway']?.toString() ?? fallback.defaultGateway,
      sslEnabled: json['ssl_enabled'] != false,
      epsEnabled: json['eps_enabled'] == true,
      epsInitUrl: _url(json['eps_init_url'], fallback.epsInitUrl),
      epsSuccessUrl: _url(json['eps_success_url'], fallback.epsSuccessUrl),
      epsFailUrl: _url(json['eps_fail_url'], fallback.epsFailUrl),
      epsCancelUrl: _url(json['eps_cancel_url'], fallback.epsCancelUrl),
    );
  }

  static String _url(Object? value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}

class ServiceRuntimeSetting {
  const ServiceRuntimeSetting({
    this.enabled = true,
    this.charge = 0,
    this.minAmount = 10,
    this.maxAmount = 500000,
  });

  final bool enabled;
  final double charge;
  final double minAmount;
  final double maxAmount;

  factory ServiceRuntimeSetting.defaultValue() {
    return const ServiceRuntimeSetting();
  }

  factory ServiceRuntimeSetting.fromJson(
    Map<String, dynamic> json, {
    required ServiceRuntimeSetting fallback,
  }) {
    return ServiceRuntimeSetting(
      enabled: json['enabled'] != false,
      charge: double.tryParse(json['charge']?.toString() ?? '') ?? fallback.charge,
      minAmount: double.tryParse(json['min_amount']?.toString() ?? '') ?? fallback.minAmount,
      maxAmount: double.tryParse(json['max_amount']?.toString() ?? '') ?? fallback.maxAmount,
    );
  }
}
