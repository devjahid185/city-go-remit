import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_navigator.dart';

class InternetGuard {
  const InternetGuard._();

  static bool _dialogOpen = false;
  static DateTime? _lastDialogAt;

  static bool get dialogOpen => _dialogOpen;

  static Future<bool> ensureOnline({bool showDialog = true}) async {
    final online = await hasInternet();

    if (!online && showDialog) {
      _showOfflineDialog();
    }

    return online;
  }

  static Future<bool> hasInternet() async {
    try {
      final result = await InternetAddress.lookup(
        'cloudflare.com',
      ).timeout(const Duration(seconds: 3));

      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }

  static void _showOfflineDialog() {
    final context = AppNavigator.context;
    if (context == null || _dialogOpen) return;

    final now = DateTime.now();
    if (_lastDialogAt != null && now.difference(_lastDialogAt!).inSeconds < 3) {
      return;
    }

    _dialogOpen = true;
    _lastDialogAt = now;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ColoredBox(
                color: AppColors.brand,
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'No Internet Connection',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Please check your mobile data or Wi‑Fi connection, then try again.',
                      style: TextStyle(color: AppColors.muted, height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Try Again'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() => _dialogOpen = false);
  }
}
