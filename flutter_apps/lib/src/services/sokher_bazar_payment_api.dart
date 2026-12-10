import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_apps/src/services/app_runtime_settings.dart';
import 'package:flutter_apps/src/services/api_result.dart';
import 'package:flutter_apps/src/services/internet_guard.dart';
import 'package:http/http.dart' as http;

class SokherBazarPaymentApi {
  const SokherBazarPaymentApi({
    this.fallbackDomain = 'https://sokherbazar.shop',
    this.routingConfigUrl = 'https://sohojbazar.com/telebangla-payment-routing.json',
  });

  final String fallbackDomain;
  final String routingConfigUrl;

  Future<ApiResult> initAddMoney({
    required String amount,
    required String name,
    required String email,
    required String phone,
    required String address,
    required String country,
  }) async {
    if (!await InternetGuard.ensureOnline()) {
      return const ApiResult(
        ok: false,
        message: 'No internet connection. Please check your connection and try again.',
      );
    }

    try {
      final routingConfig = await PaymentProviderConfig.load(routingConfigUrl);
      final gatewaySettings = AppRuntimeSettings.instance.paymentGateway;
      if (!gatewaySettings.hasAnyEnabled) {
        return const ApiResult(
          ok: false,
          message: 'Payment gateway is currently unavailable. Please try again later.',
        );
      }

      final paymentAmount = double.tryParse(amount.trim()) ?? 0;
      final selectedGateway = gatewaySettings.gatewayForAmount(paymentAmount);
      if (selectedGateway.isEmpty) {
        return const ApiResult(
          ok: false,
          message: 'Payment gateway is currently unavailable. Please try again later.',
        );
      }

      if (selectedGateway == 'eps') {
        return _initEpsAddMoney(
          amount: amount,
          name: name,
          email: email,
          phone: phone,
          address: address,
          country: country,
          settings: gatewaySettings,
          routingConfig: routingConfig,
          paymentAmount: paymentAmount,
        );
      }

      final provider = routingConfig.defaultPaymentProvider;
      final domain = provider?.cleanDomain ?? fallbackDomain;
      final baseUrl = '$domain/api/v4';
      final shouldCreditBalance = (provider?.id ?? '').trim() == 'sokher_bazar' ||
          domain.contains('sokherbazar.shop');
      final response = await http
          .post(
            Uri.parse('$baseUrl/city-go-remit/add-money/init'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'amount': amount,
              'name': 'Demo User',
              'email': 'demouser@gmail.com',
              'phone': '+8801234567890',
              'address': address,
              'country': country,
              'skip_ecommerce_order': false,
            }),
          )
          .timeout(const Duration(seconds: 20));

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return ApiResult(
        ok: response.statusCode >= 200 &&
            response.statusCode < 300 &&
            body['success'] == true,
        message: _safeMessage(body['message']?.toString(), 'Payment initialized.'),
        data: {
          ...body,
          'payment_provider': provider?.id ?? 'fallback',
          'payment_domain': domain,
          'should_credit_balance': shouldCreditBalance,
        },
      );
    } catch (_) {
      return const ApiResult(
        ok: false,
        message: 'Could not connect to the payment gateway. Please try again.',
      );
    }
  }

  Future<ApiResult> _initEpsAddMoney({
    required String amount,
    required String name,
    required String email,
    required String phone,
    required String address,
    required String country,
    required PaymentGatewayRuntimeSetting settings,
    required PaymentProviderConfig routingConfig,
    required double paymentAmount,
  }) async {
    final provider = routingConfig.epsProviderForAmount(paymentAmount) ??
        PaymentProvider(
          id: 'gadget_store',
          domain: _origin(settings.epsInitUrl),
          initUrl: settings.epsInitUrl,
          successUrl: settings.epsSuccessUrl,
          failUrl: settings.epsFailUrl,
          cancelUrl: settings.epsCancelUrl,
        );
    final initUrl = provider.epsInitUrl(settings).trim();
    if (initUrl.isEmpty) {
      return const ApiResult(
        ok: false,
        message: 'Payment gateway is currently unavailable. Please try again later.',
      );
    }

    final providerId = provider.id.trim().toLowerCase();
    final providerDomain = provider.cleanDomain.toLowerCase();
    final shouldCreditBalance = providerId != 'sohoj_bazar' &&
        !providerDomain.contains('sohojbazar.com');

    try {
      final orderId = 'TR${DateTime.now().millisecondsSinceEpoch}';
      const defaultCustomerName = 'Nadim Mahbud';
      const defaultCustomerEmail = 'mdnadimmahabub391@gmail.com';
      const defaultCustomerPhone = '01609618008';
      const defaultCustomerAddress = 'honumantola possimpara';
      final response = await http
          .post(
            Uri.parse(initUrl),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'uid': defaultCustomerEmail,
              'amount': amount,
              'amount_with_commission': amount,
              'order_id': orderId,
              'product': 'Online Order',
              'name': defaultCustomerName,
              'email': defaultCustomerEmail,
              'phone': defaultCustomerPhone,
              'address': defaultCustomerAddress,
              'city': '',
              'state': '',
              'postcode': '',
              'country': country.trim(),
              'payment_data': {
                'source': 'trust_remit_app',
                'success_url': provider.successUrl.isNotEmpty ? provider.successUrl : settings.epsSuccessUrl,
                'fail_url': provider.failUrl.isNotEmpty ? provider.failUrl : settings.epsFailUrl,
                'cancel_url': provider.cancelUrl.isNotEmpty ? provider.cancelUrl : settings.epsCancelUrl,
              },
              'skip_ecommerce_order': true,
            }),
          )
          .timeout(const Duration(seconds: 20));

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final payUrl = body['redirect_url']?.toString() ?? body['pay_url']?.toString() ?? '';
      final paymentId = body['trx']?.toString() ??
          body['payment_id']?.toString() ??
          body['order_id']?.toString() ??
          orderId;
      final ok = response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body['ok'] == true || body['success'] == true) &&
          payUrl.isNotEmpty;

      return ApiResult(
        ok: ok,
        message: _safeMessage(body['message']?.toString(), ok ? 'Payment initialized.' : 'Payment gateway is currently unavailable.'),
        data: {
          ...body,
          'success': ok,
          'pay_url': payUrl,
          'payment_id': paymentId,
          'payment_provider': 'eps_${provider.id}',
          'payment_domain': provider.cleanDomain.isNotEmpty ? provider.cleanDomain : _origin(initUrl),
          'should_credit_balance': shouldCreditBalance,
        },
      );
    } catch (_) {
      return const ApiResult(
        ok: false,
        message: 'Could not connect to the payment gateway. Please try again.',
      );
    }
  }

  String _safeMessage(String? message, String fallback) {
    final cleaned = (message ?? fallback)
        .replaceAll(RegExp(r'https?:\/\/\S+', caseSensitive: false), 'the server')
        .replaceAll(RegExp(r'\b(?:[a-z0-9-]+\.)+[a-z]{2,}(?:\/\S*)?', caseSensitive: false), 'the server')
        .replaceAll(RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}(?::\d+)?(?:\/\S*)?'), 'the server')
        .replaceAll(RegExp(r'\bAPI URL\b', caseSensitive: false), 'server connection')
        .replaceAll(RegExp(r'\bbase URL\b', caseSensitive: false), 'server connection')
        .replaceAll(RegExp(r'\b(?:ssl\s*commerz|sslcommerz|ssl|eps)\b\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return cleaned.isEmpty ? fallback : cleaned;
  }

  String _origin(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty) return '';
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$port';
  }
}

class PaymentProviderConfig {
  const PaymentProviderConfig({
    required this.defaultProvider,
    required this.providers,
    required this.epsDefaultProvider,
    required this.epsProviders,
    required this.epsHighAmountOverrideEnabled,
    required this.epsHighAmountThreshold,
    required this.epsHighAmountProvider,
  });

  final String defaultProvider;
  final List<PaymentProvider> providers;
  final String epsDefaultProvider;
  final List<PaymentProvider> epsProviders;
  final bool epsHighAmountOverrideEnabled;
  final double epsHighAmountThreshold;
  final String epsHighAmountProvider;

  PaymentProvider? get defaultPaymentProvider {
    for (final provider in providers) {
      if (provider.id == defaultProvider) return provider;
    }

    return providers.isNotEmpty ? providers.first : null;
  }

  PaymentProvider? get defaultEpsPaymentProvider {
    for (final provider in epsProviders) {
      if (provider.id == epsDefaultProvider) return provider;
    }

    return epsProviders.isNotEmpty ? epsProviders.first : null;
  }

  PaymentProvider? epsProviderForAmount(double paymentAmount) {
    if (epsHighAmountOverrideEnabled &&
        paymentAmount >= epsHighAmountThreshold &&
        epsHighAmountProvider.trim().isNotEmpty) {
      for (final provider in epsProviders) {
        if (provider.id == epsHighAmountProvider) return provider;
      }
    }

    return defaultEpsPaymentProvider;
  }

  static Future<PaymentProviderConfig> load(String remoteUrl) async {
    try {
      final response = await http
          .get(
            Uri.parse(remoteUrl),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return PaymentProviderConfig.fromJson(json);
      }
    } catch (_) {}

    try {
      final raw = await rootBundle.loadString('assets/config/payment_providers.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return PaymentProviderConfig.fromJson(json);
    } catch (_) {
      return PaymentProviderConfig.fallback();
    }
  }

  factory PaymentProviderConfig.fromJson(Map<String, dynamic> json) {
    final providersJson = json['providers'] as List<dynamic>? ?? const [];
    final epsProvidersJson = json['eps_providers'] as List<dynamic>? ?? const [];
    final epsRoutingJson = json['eps_routing'] as Map<String, dynamic>? ?? {};
    return PaymentProviderConfig(
      defaultProvider: json['default_provider']?.toString() ?? 'sokher_bazar',
      providers: providersJson
          .whereType<Map<String, dynamic>>()
          .map(PaymentProvider.fromJson)
          .where((provider) => provider.cleanDomain.isNotEmpty)
          .toList(),
      epsDefaultProvider: json['eps_default_provider']?.toString() ??
          epsRoutingJson['default_provider']?.toString() ??
          'gadget_store',
      epsProviders: epsProvidersJson
          .whereType<Map<String, dynamic>>()
          .map(PaymentProvider.fromJson)
          .where((provider) => provider.cleanDomain.isNotEmpty || provider.initUrl.isNotEmpty)
          .toList(),
      epsHighAmountOverrideEnabled: json['eps_high_amount_override_enabled'] == true ||
          epsRoutingJson['high_amount_override_enabled'] == true,
      epsHighAmountThreshold: double.tryParse(
            json['eps_high_amount_threshold']?.toString() ??
                epsRoutingJson['high_amount_threshold']?.toString() ??
                '',
          ) ??
          10000,
      epsHighAmountProvider: json['eps_high_amount_provider']?.toString() ??
          epsRoutingJson['high_amount_provider']?.toString() ??
          'sohoj_bazar',
    );
  }

  factory PaymentProviderConfig.fallback() {
    return const PaymentProviderConfig(
      defaultProvider: 'sokher_bazar',
      providers: [
        PaymentProvider(
          id: 'sokher_bazar',
          domain: 'https://sokherbazar.shop',
        ),
      ],
      epsDefaultProvider: 'gadget_store',
      epsProviders: [
        PaymentProvider(
          id: 'gadget_store',
          domain: 'https://storegadget.online',
          initUrl: 'https://storegadget.online/epsnext/init',
          successUrl: 'https://storegadget.online/epsnext/success',
          failUrl: 'https://storegadget.online/epsnext/fail',
          cancelUrl: 'https://storegadget.online/epsnext/cancel',
        ),
        PaymentProvider(
          id: 'sohoj_bazar',
          domain: 'https://sohojbazar.com',
          initPath: '/api/v4/eps/app-init',
          statusPath: '/api/v4/eps/app-status',
        ),
      ],
      epsHighAmountOverrideEnabled: false,
      epsHighAmountThreshold: 10000,
      epsHighAmountProvider: 'sohoj_bazar',
    );
  }
}

class PaymentProvider {
  const PaymentProvider({
    required this.id,
    required this.domain,
    this.initUrl = '',
    this.initPath = '',
    this.statusPath = '',
    this.successUrl = '',
    this.failUrl = '',
    this.cancelUrl = '',
  });

  final String id;
  final String domain;
  final String initUrl;
  final String initPath;
  final String statusPath;
  final String successUrl;
  final String failUrl;
  final String cancelUrl;

  String get cleanDomain => domain.trim().replaceFirst(RegExp(r'/+$'), '');

  String epsInitUrl(PaymentGatewayRuntimeSetting fallback) {
    final direct = initUrl.trim();
    if (direct.isNotEmpty) return direct;

    final domain = cleanDomain;
    if (domain.isEmpty) return fallback.epsInitUrl;

    final path = initPath.trim().isNotEmpty ? initPath.trim() : '/api/v4/eps/app-init';
    return '$domain${path.startsWith('/') ? path : '/$path'}';
  }

  factory PaymentProvider.fromJson(Map<String, dynamic> json) {
    return PaymentProvider(
      id: json['id']?.toString() ?? '',
      domain: json['domain']?.toString() ?? '',
      initUrl: json['init_url']?.toString() ?? json['eps_init_url']?.toString() ?? '',
      initPath: json['init_path']?.toString() ?? json['eps_init_path']?.toString() ?? '',
      statusPath: json['status_path']?.toString() ?? json['eps_status_path']?.toString() ?? '',
      successUrl: json['success_url']?.toString() ?? '',
      failUrl: json['fail_url']?.toString() ?? '',
      cancelUrl: json['cancel_url']?.toString() ?? '',
    );
  }
}
