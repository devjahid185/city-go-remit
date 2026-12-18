import 'dart:convert';

import 'package:flutter_apps/src/features/auth/models/geo_location.dart';
import 'package:flutter_apps/src/services/internet_guard.dart';
import 'package:flutter_apps/src/services/location_service.dart';
import 'package:http/http.dart' as http;

class PrayerScheduleService {
  const PrayerScheduleService({
    LocationService locationService = const LocationService(),
  }) : _locationService = locationService;

  final LocationService _locationService;

  Future<PrayerSchedule?> loadToday() async {
    final online = await InternetGuard.ensureOnline();
    if (!online) return null;

    final location = await _locationService.detect();
    final city = _safeLocationValue(location.city) ?? location.countryName;
    final country = location.countryCode.trim().isNotEmpty
        ? location.countryCode
        : location.countryName;
    final method = _calculationMethod(location.countryCode);
    final school = _juristicSchool(location.countryCode);
    final localToday = location.timeAt(DateTime.now().toUtc());
    final datePath = _datePath(localToday);

    try {
      final latitude = location.latitude;
      final longitude = location.longitude;
      final uri = latitude != null && longitude != null
          ? Uri.https('api.aladhan.com', '/v1/timings/$datePath', {
              'latitude': latitude.toString(),
              'longitude': longitude.toString(),
              'method': method.toString(),
              'school': school.toString(),
              if (location.timezone?.isNotEmpty == true)
                'timezonestring': location.timezone!,
            })
          : Uri.https('api.aladhan.com', '/v1/timingsByCity/$datePath', {
              'city': city,
              'country': country,
              'method': method.toString(),
              'school': school.toString(),
              if (location.timezone?.isNotEmpty == true)
                'timezonestring': location.timezone!,
            });
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) return null;

      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final data = payload['data'] as Map<String, dynamic>? ?? {};
      final timings = data['timings'] as Map<String, dynamic>? ?? {};
      final readableDate =
          (data['date'] as Map<String, dynamic>?)?['readable']?.toString() ??
          '';

      final prayers = <PrayerTime>[
        PrayerTime(name: 'Fajr', time: _cleanTime(timings['Fajr'])),
        PrayerTime(name: 'Sunrise', time: _cleanTime(timings['Sunrise'])),
        PrayerTime(name: 'Dhuhr', time: _cleanTime(timings['Dhuhr'])),
        PrayerTime(name: 'Asr', time: _cleanTime(timings['Asr'])),
        PrayerTime(name: 'Maghrib', time: _cleanTime(timings['Maghrib'])),
        PrayerTime(name: 'Isha', time: _cleanTime(timings['Isha'])),
      ].where((prayer) => prayer.time.isNotEmpty).toList();

      if (prayers.isEmpty) return null;

      return PrayerSchedule(
        location: location,
        dateLabel: readableDate,
        prayers: prayers,
      );
    } catch (_) {
      return null;
    }
  }

  static String? _safeLocationValue(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static String _cleanTime(Object? value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return '';
    return raw.split(' ').first.trim();
  }

  static int _calculationMethod(String countryCode) {
    return switch (countryCode.trim().toUpperCase()) {
      'BD' || 'IN' || 'PK' || 'AF' => 1,
      'US' || 'CA' => 2,
      'SA' => 4,
      'EG' => 5,
      'AE' || 'OM' || 'BH' => 8,
      'KW' => 9,
      'QA' => 10,
      'SG' || 'BN' => 11,
      'FR' => 12,
      'TR' => 13,
      'RU' => 14,
      'MY' => 17,
      'TN' => 18,
      'DZ' => 19,
      'ID' => 20,
      'MA' => 21,
      'PT' => 22,
      'JO' => 23,
      _ => 3,
    };
  }

  static int _juristicSchool(String countryCode) {
    return switch (countryCode.trim().toUpperCase()) {
      'BD' || 'IN' || 'PK' || 'AF' => 1,
      _ => 0,
    };
  }

  static String _datePath(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day-$month-${date.year}';
  }
}

class PrayerSchedule {
  const PrayerSchedule({
    required this.location,
    required this.dateLabel,
    required this.prayers,
  });

  final GeoLocation location;
  final String dateLabel;
  final List<PrayerTime> prayers;

  DateTime currentTime([DateTime? instant]) {
    return location.timeAt(instant ?? DateTime.now().toUtc());
  }

  int get activePrayerIndex {
    final now = currentTime();
    var activeIndex = prayers.isEmpty ? -1 : prayers.length - 1;

    for (var index = 0; index < prayers.length; index++) {
      final time = prayers[index].asDateTime(now);
      if (time == null) continue;
      if (now.isBefore(time)) return activeIndex;
      activeIndex = index;
    }

    return activeIndex;
  }
}

class PrayerTime {
  const PrayerTime({required this.name, required this.time});

  final String name;
  final String time;

  DateTime? asDateTime(DateTime base) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return DateTime(base.year, base.month, base.day, hour, minute);
  }
}
