import 'dart:convert';

import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:http/http.dart' as http;

class LocationService {
  const LocationService();

  static const _endpoints = [
    'https://ipapi.co/json/',
    'https://ipwho.is/',
    'https://ipinfo.io/json',
    'https://geolocation-db.com/json/',
    'https://api.country.is/',
  ];

  static const _dialCodes = {
    'BD': '+880',
    'IN': '+91',
    'PK': '+92',
    'US': '+1',
    'GB': '+44',
    'AE': '+971',
    'SA': '+966',
    'MY': '+60',
    'SG': '+65',
    'CA': '+1',
    'AU': '+61',
  };

  static const _countryNames = {
    'BD': 'Bangladesh',
    'IN': 'India',
    'PK': 'Pakistan',
    'US': 'United States',
    'GB': 'United Kingdom',
    'AE': 'United Arab Emirates',
    'SA': 'Saudi Arabia',
    'MY': 'Malaysia',
    'SG': 'Singapore',
    'CA': 'Canada',
    'AU': 'Australia',
  };

  Future<GeoLocation> detect() async {
    for (final endpoint in _endpoints) {
      final location = await _detectFrom(endpoint);
      if (location != null) return location;
    }

    return GeoLocation.fallback();
  }

  Future<GeoLocation?> _detectFrom(String endpoint) async {
    try {
      final response = await http
          .get(Uri.parse(endpoint), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 6));
      if (response.statusCode < 200 || response.statusCode >= 300) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['success'] == false || data['status'] == 'fail') return null;

      final countryCode = _value(data, [
        'country_code',
        'countryCode',
        'country',
      ]).toUpperCase();
      if (countryCode.length != 2) return null;

      final countryName = _value(data, [
        'country_name',
        'countryName',
        'country_name_en',
        'country',
      ]);
      final city = _value(data, ['city']);
      final ip = _value(data, ['ip', 'query', 'IPv4']);
      final timezone = _timezone(data);
      final utcOffsetMinutes = _utcOffsetMinutes(data);
      final coordinates = _coordinates(data);

      return GeoLocation(
        countryName: countryName.length == 2
            ? (_countryNames[countryCode] ?? countryCode)
            : (countryName.isEmpty
                  ? (_countryNames[countryCode] ?? countryCode)
                  : countryName),
        countryCode: countryCode,
        dialCode: _dialCodes[countryCode] ?? '+880',
        flag: _flagFromCountryCode(countryCode),
        city: city.isEmpty ? null : city,
        ip: ip.isEmpty ? null : ip,
        timezone: timezone,
        utcOffsetMinutes: utcOffsetMinutes,
        latitude: coordinates.$1,
        longitude: coordinates.$2,
      );
    } catch (_) {
      return null;
    }
  }

  String _value(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }

    return '';
  }

  String? _timezone(Map<String, dynamic> data) {
    final value = data['timezone'];
    if (value is Map<String, dynamic>) {
      final id = _value(value, ['id', 'name', 'zone']);
      return id.isEmpty ? null : id;
    }

    final timezone = value?.toString().trim() ?? '';
    return timezone.isEmpty ? null : timezone;
  }

  int? _utcOffsetMinutes(Map<String, dynamic> data) {
    final timezone = data['timezone'];
    final candidates = <Object?>[
      data['utc_offset'],
      data['utcOffset'],
      if (timezone is Map<String, dynamic>) timezone['utc'],
      if (timezone is Map<String, dynamic>) timezone['offset'],
    ];

    for (final candidate in candidates) {
      final parsed = _parseUtcOffset(candidate);
      if (parsed != null) return parsed;
    }

    return null;
  }

  int? _parseUtcOffset(Object? value) {
    if (value == null) return null;
    if (value is num) {
      final number = value.toInt();
      return number.abs() > 24 * 60 ? number ~/ 60 : number;
    }

    final raw = value.toString().trim().toUpperCase().replaceFirst('UTC', '');
    final match = RegExp(r'^([+-])(\d{2}):?(\d{2})$').firstMatch(raw);
    if (match != null) {
      final hours = int.parse(match.group(2)!);
      final minutes = int.parse(match.group(3)!);
      final total = hours * 60 + minutes;
      return match.group(1) == '-' ? -total : total;
    }

    final seconds = int.tryParse(raw);
    if (seconds == null) return null;
    return seconds.abs() > 24 * 60 ? seconds ~/ 60 : seconds;
  }

  (double?, double?) _coordinates(Map<String, dynamic> data) {
    var latitude = _doubleValue(data['latitude'] ?? data['lat']);
    var longitude = _doubleValue(
      data['longitude'] ?? data['lon'] ?? data['lng'],
    );

    final location = data['loc']?.toString().split(',');
    if ((latitude == null || longitude == null) && location?.length == 2) {
      final parts = location!;
      latitude ??= _doubleValue(parts[0]);
      longitude ??= _doubleValue(parts[1]);
    }

    return (latitude, longitude);
  }

  double? _doubleValue(Object? value) {
    return double.tryParse(value?.toString().trim() ?? '');
  }

  String _flagFromCountryCode(String countryCode) {
    if (countryCode.length != 2) return '🇧🇩';
    final first = countryCode.codeUnitAt(0) - 65 + 0x1F1E6;
    final second = countryCode.codeUnitAt(1) - 65 + 0x1F1E6;
    return String.fromCharCodes([first, second]);
  }
}
