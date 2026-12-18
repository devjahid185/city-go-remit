class GeoLocation {
  const GeoLocation({
    required this.countryName,
    required this.countryCode,
    required this.dialCode,
    required this.flag,
    this.city,
    this.ip,
    this.timezone,
    this.utcOffsetMinutes,
    this.latitude,
    this.longitude,
  });

  final String countryName;
  final String countryCode;
  final String dialCode;
  final String flag;
  final String? city;
  final String? ip;
  final String? timezone;
  final int? utcOffsetMinutes;
  final double? latitude;
  final double? longitude;

  String get addressHint {
    final resolvedCity = city == null || city!.isEmpty ? countryName : city!;
    return '$resolvedCity, $countryName';
  }

  DateTime timeAt(DateTime instant) {
    final offset = utcOffsetMinutes;
    if (offset == null) return instant.toLocal();

    final shifted = instant.toUtc().add(Duration(minutes: offset));
    return DateTime(
      shifted.year,
      shifted.month,
      shifted.day,
      shifted.hour,
      shifted.minute,
      shifted.second,
      shifted.millisecond,
      shifted.microsecond,
    );
  }

  factory GeoLocation.fallback() {
    return const GeoLocation(
      countryName: 'Bangladesh',
      countryCode: 'BD',
      dialCode: '+880',
      flag: '🇧🇩',
      city: 'Dhaka',
      timezone: 'Asia/Dhaka',
      utcOffsetMinutes: 360,
      latitude: 23.8103,
      longitude: 90.4125,
    );
  }
}
