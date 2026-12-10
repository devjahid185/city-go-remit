import 'package:flutter/services.dart';

class LinkLauncher {
  const LinkLauncher();

  static const _channel = MethodChannel('city_go_remit/links');

  Future<bool> open(String url) async {
    final normalized = _normalize(url);
    if (normalized.isEmpty) return false;

    try {
      return await _channel.invokeMethod<bool>('openUrl', {'url': normalized}) ?? false;
    } catch (_) {
      return false;
    }
  }

  String _normalize(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return '';

    if (trimmed.startsWith('@')) {
      return 'https://t.me/${trimmed.substring(1)}';
    }

    final parsed = Uri.tryParse(trimmed);
    if (parsed != null && parsed.hasScheme) return trimmed;

    return 'https://$trimmed';
  }
}
