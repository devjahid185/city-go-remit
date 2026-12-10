import 'package:facebook_app_events/facebook_app_events.dart';

class MetaAppEventsService {
  MetaAppEventsService._();

  static final MetaAppEventsService instance = MetaAppEventsService._();

  final FacebookAppEvents _events = FacebookAppEvents();

  Future<void> initialize() async {
    try {
      await _events.setAutoLogAppEventsEnabled(true);
      await _events.setAdvertiserIdCollectionEnabled(true);
      await _events.activateApp();
    } catch (_) {}
  }

  Future<void> identifyUser({
    required String email,
    required String phone,
    required String name,
  }) async {
    try {
      final parts = name.trim().split(RegExp(r'\s+'));
      await _events.setUserData(
        email: email.trim().isEmpty ? null : email.trim(),
        phone: phone.trim().isEmpty ? null : phone.trim(),
        firstName: parts.isEmpty ? null : parts.first,
        lastName: parts.length < 2 ? null : parts.sublist(1).join(' '),
        externalId: email.trim().isEmpty ? null : email.trim(),
      );
    } catch (_) {}
  }

  Future<void> clearUser() async {
    try {
      await _events.clearUserData();
      await _events.clearUserID();
    } catch (_) {}
  }

  Future<void> logLogin({required String method}) async {
    await _log('trust_remit_login', {'method': method});
  }

  Future<void> logRegistrationSubmitted({required String method}) async {
    await _log('trust_remit_registration_submitted', {'method': method});
  }

  Future<void> logRegistrationCompleted({required String method}) async {
    try {
      await _events.logCompletedRegistration(registrationMethod: method);
    } catch (_) {}
    await _log('trust_remit_registration_completed', {'method': method});
  }

  Future<void> logRechargeRequested({
    required double amount,
    required String operatorName,
  }) async {
    await _log(
      'trust_remit_recharge_requested',
      {
        'amount': amount,
        'currency': 'BDT',
        'operator': operatorName,
      },
      valueToSum: amount,
    );
  }

  Future<void> logRechargeCompleted({
    required double amount,
    required String operatorName,
  }) async {
    await _log(
      'trust_remit_recharge_completed',
      {
        'amount': amount,
        'currency': 'BDT',
        'operator': operatorName,
      },
      valueToSum: amount,
    );
  }

  Future<void> logDriveOfferRequested({
    required double amount,
    required String operatorName,
  }) async {
    await _log(
      'trust_remit_drive_offer_requested',
      {
        'amount': amount,
        'currency': 'BDT',
        'operator': operatorName,
      },
      valueToSum: amount,
    );
  }

  Future<void> logDriveOfferCompleted({
    required double amount,
    required String operatorName,
  }) async {
    await _log(
      'trust_remit_drive_offer_completed',
      {
        'amount': amount,
        'currency': 'BDT',
        'operator': operatorName,
      },
      valueToSum: amount,
    );
  }

  Future<void> logAddMoneyInitiated({
    required double amount,
    required String currency,
    required String provider,
  }) async {
    try {
      await _events.logInitiatedCheckout(
        totalPrice: amount,
        currency: currency,
        contentType: 'add_money',
        contentId: provider,
        paymentInfoAvailable: true,
      );
    } catch (_) {}
    await _log(
      'trust_remit_add_money_initiated',
      {
        'amount': amount,
        'currency': currency,
        'provider': provider,
      },
      valueToSum: amount,
    );
  }

  Future<void> logAddMoneyCompleted({
    required double amount,
    required String currency,
    required String provider,
  }) async {
    await _log(
      'trust_remit_add_money_completed',
      {
        'amount': amount,
        'currency': currency,
        'provider': provider,
      },
      valueToSum: amount,
    );
  }

  Future<void> _log(
    String name,
    Map<String, dynamic> parameters, {
    double? valueToSum,
  }) async {
    try {
      await _events.logEvent(
        name: name,
        parameters: parameters,
        valueToSum: valueToSum,
      );
    } catch (_) {}
  }
}
