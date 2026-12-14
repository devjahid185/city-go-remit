import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InAppUpdateService {
  InAppUpdateService._();

  static final instance = InAppUpdateService._();

  static const _lastPromptKey = 'in_app_update_last_prompt_at';
  static const _promptCooldown = Duration(hours: 6);

  bool _checking = false;
  StreamSubscription<InstallStatus>? _installSubscription;

  Future<void> checkForUpdate() async {
    if (_checking || kIsWeb || !Platform.isAndroid) return;

    _checking = true;
    try {
      if (!await _canPromptNow()) return;

      final info = await InAppUpdate.checkForUpdate().timeout(
        const Duration(seconds: 12),
      );

      if (info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        await _performImmediateIfAllowed(info);
        return;
      }

      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }

      await _markPrompted();

      if (_shouldUseImmediateUpdate(info)) {
        await _performImmediateIfAllowed(info);
        return;
      }

      if (info.flexibleUpdateAllowed) {
        await _startFlexibleUpdate();
      }
    } on PlatformException {
      // In-app updates only work when installed from Google Play.
    } on TimeoutException {
      // Avoid blocking app startup on slow Play Store responses.
    } catch (_) {
      // Update checks should never interrupt the app experience.
    } finally {
      _checking = false;
    }
  }

  Future<bool> _canPromptNow() async {
    final prefs = await SharedPreferences.getInstance();
    final lastPrompt = prefs.getInt(_lastPromptKey) ?? 0;
    if (lastPrompt <= 0) return true;

    final lastPromptAt = DateTime.fromMillisecondsSinceEpoch(lastPrompt);
    return DateTime.now().difference(lastPromptAt) >= _promptCooldown;
  }

  Future<void> _markPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastPromptKey, DateTime.now().millisecondsSinceEpoch);
  }

  bool _shouldUseImmediateUpdate(AppUpdateInfo info) {
    if (!info.immediateUpdateAllowed) return false;
    if (info.updatePriority >= 4) return true;

    final staleDays = info.clientVersionStalenessDays;
    return staleDays != null && staleDays >= 7;
  }

  Future<void> _performImmediateIfAllowed(AppUpdateInfo info) async {
    if (!info.immediateUpdateAllowed) return;
    await InAppUpdate.performImmediateUpdate();
  }

  Future<void> _startFlexibleUpdate() async {
    _installSubscription ??=
        InAppUpdate.installUpdateListener.listen((status) async {
      if (status == InstallStatus.downloaded) {
        await InAppUpdate.completeFlexibleUpdate();
      }
    });

    final result = await InAppUpdate.startFlexibleUpdate();
    if (result == AppUpdateResult.success) {
      await InAppUpdate.completeFlexibleUpdate();
    }
  }

  Future<void> dispose() async {
    await _installSubscription?.cancel();
    _installSubscription = null;
  }
}
