import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/features/finance/pages/add_money_page.dart';
import 'package:flutter_apps/src/features/finance/pages/bank_transfer_page.dart';
import 'package:flutter_apps/src/features/finance/pages/bill_payment_page.dart';
import 'package:flutter_apps/src/features/finance/pages/drive_offer_page.dart';
import 'package:flutter_apps/src/features/finance/pages/live_chat_page.dart';
import 'package:flutter_apps/src/features/finance/pages/mobile_recharge_page.dart';
import 'package:flutter_apps/src/features/finance/pages/notification_center_page.dart';
import 'package:flutter_apps/src/features/finance/widgets/service_tile.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/link_launcher.dart';
import 'package:flutter_apps/src/services/prayer_schedule_service.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class FinanceHomeTab extends StatefulWidget {
  const FinanceHomeTab({
    required this.name,
    required this.onOpenServices,
    super.key,
  });

  final String name;
  final VoidCallback onOpenServices;

  @override
  State<FinanceHomeTab> createState() => _FinanceHomeTabState();
}

class _FinanceHomeTabState extends State<FinanceHomeTab> {
  final _cardKey = GlobalKey<_CardPreviewState>();
  final _api = AuthApi();
  String _youtubeUrl = '';
  Map<String, dynamic> _serviceSettings = {};

  @override
  void initState() {
    super.initState();
    _loadAppSettings();
  }

  @override
  void didUpdateWidget(covariant FinanceHomeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _cardKey.currentState?.refreshProfile();
  }

  @override
  Widget build(BuildContext context) {
    final services = [
      _HomeServiceItem(
        key: 'bank_transfer',
        icon: Icons.sync_alt_rounded,
        label: AppText.t('bank_transfer'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const BankTransferPage())),
      ),
      _HomeServiceItem(
        key: 'mobile_recharge',
        icon: Icons.phone_iphone_rounded,
        label: AppText.t('mobile_recharge'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MobileRechargePage())),
      ),
      _HomeServiceItem(
        key: 'bill_payment',
        icon: Icons.receipt_long_rounded,
        label: AppText.t('bill_payment'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const BillPaymentPage())),
      ),
      _HomeServiceItem(
        key: 'drive_offer',
        icon: Icons.wifi_tethering_rounded,
        label: AppText.t('drive_offer'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const DriveOfferPage())),
      ),
    ].where((service) => _serviceEnabled(service.key)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HomeAccountHeader(
          name: widget.name,
          onChatTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const LiveChatPage())),
          onNotificationTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationCenterPage()),
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Container(
                color: AppColors.brand,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: _CardPreview(
                  key: _cardKey,
                  addMoneyEnabled: _serviceEnabled('add_money'),
                ),
              ),
              const _HomeBannerCarousel(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _AddMoneyVideoCard(onTap: _openAddMoneyVideo),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: AppSectionTitle(
                  AppText.t('payment_services'),
                  trailing: TextButton(
                    onPressed: widget.onOpenServices,
                    child: Text(AppText.t('see_all')),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _HomeServiceGrid(services: services),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 28, 16, 24),
                child: _PrayerScheduleSection(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _loadAppSettings() async {
    final result = await _api.appSettings();
    if (!mounted || !result.ok) return;
    final settings = result.data['settings'] as Map<String, dynamic>? ?? {};
    setState(() {
      _youtubeUrl = settings['youtube_url']?.toString() ?? '';
      _serviceSettings = settings['services'] as Map<String, dynamic>? ?? {};
    });
  }

  Future<void> _openAddMoneyVideo() async {
    final opened = await const LinkLauncher().open(_youtubeUrl);
    if (opened || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppText.t('social_link_unavailable').replaceFirst(':name', 'YouTube'),
        ),
      ),
    );
  }

  bool _serviceEnabled(String key) {
    final item = _serviceSettings[key];
    if (item is Map<String, dynamic>) {
      return item['enabled'] != false;
    }
    return true;
  }
}

class _AddMoneyVideoCard extends StatelessWidget {
  const _AddMoneyVideoCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 0,
      borderRadius: BorderRadius.circular(AppRadius.panel),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppRadius.panel),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.dangerSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: AppColors.danger,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppText.t('add_money_video_title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        AppText.t('add_money_video_subtitle'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.open_in_new_rounded,
                  color: AppColors.brand,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeAccountHeader extends StatelessWidget {
  const _HomeAccountHeader({
    required this.name,
    required this.onChatTap,
    required this.onNotificationTap,
  });

  final String name;
  final VoidCallback onChatTap;
  final VoidCallback onNotificationTap;

  @override
  Widget build(BuildContext context) {
    final cleanName = name.trim().isEmpty ? 'User' : name.trim();
    final initial = cleanName.substring(0, 1).toUpperCase();

    return Material(
      color: AppColors.brand,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Welcome Back',
                      style: TextStyle(
                        color: AppColors.onBrandMuted,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      cleanName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppHeaderButton(
                icon: Icons.support_agent_rounded,
                onTap: onChatTap,
              ),
              const SizedBox(width: 8),
              AppHeaderButton(
                icon: Icons.notifications_none_rounded,
                onTap: onNotificationTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Service tiles in rows of four on wide screens, two on phones.
class _HomeServiceGrid extends StatelessWidget {
  const _HomeServiceGrid({required this.services});

  final List<_HomeServiceItem> services;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 480 ? 4 : 2;

        return Column(
          children: [
            for (var start = 0; start < services.length; start += columns) ...[
              if (start > 0) const SizedBox(height: 8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: 8),
                      Expanded(
                        child: start + column < services.length
                            ? ServiceTile(
                                icon: services[start + column].icon,
                                label: services[start + column].label,
                                onTap: services[start + column].onTap,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _HomeServiceItem {
  const _HomeServiceItem({
    required this.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String key;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _PrayerScheduleSection extends StatefulWidget {
  const _PrayerScheduleSection();

  @override
  State<_PrayerScheduleSection> createState() => _PrayerScheduleSectionState();
}

class _PrayerScheduleSectionState extends State<_PrayerScheduleSection>
    with WidgetsBindingObserver {
  final _service = const PrayerScheduleService();
  PrayerSchedule? _schedule;
  bool _loading = true;
  DateTime _now = DateTime.now();
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _scheduleClockTick();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  void _scheduleClockTick() {
    _clockTimer?.cancel();
    final now = DateTime.now();
    final delay = Duration(
      seconds: 60 - now.second,
      milliseconds: -now.millisecond,
    );
    _clockTimer = Timer(delay, () {
      if (!mounted) return;
      final previous = _now;
      final next = _schedule?.currentTime() ?? DateTime.now();
      setState(() => _now = next);
      if (previous.year != next.year ||
          previous.month != next.month ||
          previous.day != next.day) {
        _load();
      }
      _scheduleClockTick();
    });
  }

  Future<void> _load() async {
    final schedule = await _service.loadToday();
    if (!mounted) return;
    setState(() {
      _schedule = schedule;
      _now = schedule?.currentTime() ?? DateTime.now();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final schedule = _schedule;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionTitle(AppText.t('prayer_schedule')),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _loading
              ? const _PrayerLoadingCard()
              : schedule == null
              ? _PrayerUnavailable(onRetry: _load)
              : _PrayerScheduleCard(schedule: schedule, now: _now),
        ),
      ],
    );
  }
}

class _PrayerScheduleCard extends StatelessWidget {
  const _PrayerScheduleCard({required this.schedule, required this.now});

  final PrayerSchedule schedule;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final filteredPrayers = schedule.prayers
        .where((prayer) => prayer.name.toLowerCase() != 'sunrise')
        .toList();
    final prayers = filteredPrayers.isEmpty
        ? schedule.prayers
        : filteredPrayers;
    final activeIndex = _activePrayerIndex(prayers, now);
    final activePrayer = prayers[activeIndex];
    final sunrise = _timeFor('Sunrise');
    final maghrib = _timeFor('Maghrib');
    final dayProgress = (now.hour * 60 + now.minute) / (24 * 60);

    return Container(
      key: ValueKey(schedule.dateLabel),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x160E493B),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          _PrayerHero(
            schedule: schedule,
            activePrayer: activePrayer,
            sunrise: sunrise,
            maghrib: maghrib,
            progress: dayProgress,
            now: now,
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                for (var index = 0; index < prayers.length; index++) ...[
                  if (index > 0) const SizedBox(height: 9),
                  _PrayerTimelineRow(
                    prayer: prayers[index],
                    active: index == activeIndex,
                    first: index == 0,
                    last: index == prayers.length - 1,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeFor(String name) {
    for (final prayer in schedule.prayers) {
      if (prayer.name.toLowerCase() == name.toLowerCase()) {
        return _formatPrayerTime(prayer.time);
      }
    }
    return '--:--';
  }
}

class _PrayerHero extends StatelessWidget {
  const _PrayerHero({
    required this.schedule,
    required this.activePrayer,
    required this.sunrise,
    required this.maghrib,
    required this.progress,
    required this.now,
  });

  final PrayerSchedule schedule;
  final PrayerTime activePrayer;
  final String sunrise;
  final String maghrib;
  final double progress;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final location = schedule.location;
    final activeName = AppText.t('prayer_${activePrayer.name.toLowerCase()}');

    return Container(
      height: 250,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: const BoxDecoration(
        color: Color(0xFF168FB2),
        borderRadius: BorderRadius.vertical(top: Radius.circular(27)),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -30,
            top: -52,
            child: _SkyGlow(size: 150, opacity: .09),
          ),
          const Positioned(
            left: -42,
            bottom: 18,
            child: _SkyGlow(size: 120, opacity: .06),
          ),
          Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .18),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(location.flag),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 165),
                          child: Text(
                            location.addressHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    schedule.dateLabel,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .82),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                activeName,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .88),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PrayerDialPainter(progress: progress),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 30),
                      child: Text(
                        _formatClockTime(now),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 29,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _PrayerHeroFact(
                      icon: Icons.wb_twilight_rounded,
                      label: AppText.t('prayer_sunrise'),
                      time: sunrise,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 34,
                    color: Colors.white.withValues(alpha: .22),
                  ),
                  Expanded(
                    child: _PrayerHeroFact(
                      icon: Icons.nights_stay_rounded,
                      label: AppText.t('prayer_maghrib'),
                      time: maghrib,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkyGlow extends StatelessWidget {
  const _SkyGlow({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _PrayerHeroFact extends StatelessWidget {
  const _PrayerHeroFact({
    required this.icon,
    required this.label,
    required this.time,
  });

  final IconData icon;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: const Color(0xFFFFD54F), size: 23),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: .78),
                fontSize: 10,
              ),
            ),
            Text(
              time,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrayerTimelineRow extends StatelessWidget {
  const _PrayerTimelineRow({
    required this.prayer,
    required this.active,
    required this.first,
    required this.last,
  });

  final PrayerTime prayer;
  final bool active;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 20,
          height: 60,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!first)
                const Positioned(
                  top: 0,
                  bottom: 30,
                  child: VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.line,
                  ),
                ),
              if (!last)
                const Positioned(
                  top: 30,
                  bottom: 0,
                  child: VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.line,
                  ),
                ),
              Container(
                width: active ? 11 : 8,
                height: active ? 11 : 8,
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.line,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: active ? AppColors.primarySoft : AppColors.surface,
                    width: active ? 3 : 1,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: active ? AppColors.primarySoft : AppColors.paper,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(
                color: active
                    ? AppColors.primary.withValues(alpha: .25)
                    : AppColors.line,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: active ? AppColors.surface : const Color(0xFFFFF8DC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _prayerIcon(prayer.name),
                    color: active
                        ? AppColors.primaryDeep
                        : const Color(0xFFE4A500),
                    size: 21,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppText.t('prayer_${prayer.name.toLowerCase()}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 14,
                          fontWeight: active
                              ? FontWeight.w800
                              : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatPrayerTime(prayer.time),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  active
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: active ? AppColors.primaryDeep : AppColors.hint,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PrayerDialPainter extends CustomPainter {
  const _PrayerDialPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 4);
    final radius = math.min(size.width / 2 - 22, size.height - 12);
    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: .28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, math.pi, math.pi, false, arcPaint);

    for (var index = 0; index <= 40; index++) {
      final angle = math.pi + (math.pi * index / 40);
      final major = index % 5 == 0;
      final outer = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final innerRadius = radius - (major ? 13 : 7);
      final inner = Offset(
        center.dx + math.cos(angle) * innerRadius,
        center.dy + math.sin(angle) * innerRadius,
      );
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = Colors.white.withValues(alpha: major ? .76 : .42)
          ..strokeWidth = major ? 1.8 : 1,
      );
    }

    final markerAngle = math.pi + math.pi * progress.clamp(0.0, 1.0);
    final marker = Offset(
      center.dx + math.cos(markerAngle) * radius,
      center.dy + math.sin(markerAngle) * radius,
    );
    canvas.drawCircle(marker, 5, Paint()..color = const Color(0xFFFFE082));
    canvas.drawCircle(
      marker,
      8,
      Paint()
        ..color = Colors.white.withValues(alpha: .25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _PrayerDialPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _PrayerLoadingCard extends StatelessWidget {
  const _PrayerLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 430,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.line),
      ),
      child: const Center(child: AppLoader(size: 30)),
    );
  }
}

int _activePrayerIndex(List<PrayerTime> prayers, DateTime now) {
  if (prayers.isEmpty) return 0;
  var activeIndex = 0;
  for (var index = 0; index < prayers.length; index++) {
    final prayerTime = prayers[index].asDateTime(now);
    if (prayerTime == null || now.isBefore(prayerTime)) break;
    activeIndex = index;
  }
  return activeIndex;
}

IconData _prayerIcon(String name) {
  return switch (name.toLowerCase()) {
    'fajr' => Icons.wb_twilight_rounded,
    'dhuhr' => Icons.light_mode_rounded,
    'asr' => Icons.sunny_snowing,
    'maghrib' => Icons.wb_twilight_rounded,
    'isha' => Icons.nights_stay_rounded,
    _ => Icons.access_time_filled_rounded,
  };
}

String _formatPrayerTime(String value) {
  final parts = value.split(':');
  if (parts.length < 2) return value;
  final rawHour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (rawHour == null || minute == null) return value;
  final suffix = rawHour >= 12 ? 'PM' : 'AM';
  final hour = rawHour == 0
      ? 12
      : rawHour > 12
      ? rawHour - 12
      : rawHour;
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $suffix';
}

String _formatClockTime(DateTime date) {
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  final hour = date.hour == 0
      ? 12
      : date.hour > 12
      ? date.hour - 12
      : date.hour;
  final minute = date.minute.toString().padLeft(2, '0');
  return '${hour.toString().padLeft(2, '0')}:$minute $suffix';
}

class _PrayerUnavailable extends StatelessWidget {
  const _PrayerUnavailable({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.location_off_rounded,
            color: AppColors.hint,
            size: 34,
          ),
          const SizedBox(height: 10),
          Text(
            AppText.t('prayer_unavailable'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 14),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(AppText.t('retry')),
          ),
        ],
      ),
    );
  }
}

class _HomeBannerCarousel extends StatefulWidget {
  const _HomeBannerCarousel();

  @override
  State<_HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<_HomeBannerCarousel> {
  final _api = AuthApi();
  final _controller = PageController(viewportFraction: .92);
  Timer? _autoSlideTimer;
  List<Map<String, dynamic>> _banners = [];
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final result = await _api.homeBanners();
    if (!mounted || !result.ok) return;
    setState(() {
      _banners = List<Map<String, dynamic>>.from(
        result.data['banners'] as List? ?? [],
      );
    });
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    if (_banners.length < 2) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_controller.hasClients) return;
      final nextIndex = (_index + 1) % _banners.length;
      _controller.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _handleTap(Map<String, dynamic> banner) {
    final type = banner['action_type']?.toString() ?? 'none';
    final value = banner['action_value']?.toString() ?? '';
    if (type != 'service') return;

    final Widget? page = switch (value) {
      'mobile_recharge' => const MobileRechargePage(),
      'bill_payment' => const BillPaymentPage(),
      'bank_transfer' => const BankTransferPage(),
      'drive_offer' => const DriveOfferPage(),
      'live_chat' => const LiveChatPage(),
      _ => null,
    };

    if (page == null) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    if (_banners.isEmpty) return const SizedBox.shrink();

    // Compact banner: about 30% shorter while the caption remains text-scale aware.
    final height = 78 + MediaQuery.textScalerOf(context).scale(46);

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height,
            child: PageView.builder(
              controller: _controller,
              itemCount: _banners.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) {
                final banner = _banners[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _HomeBannerCard(
                    banner: banner,
                    onTap: () => _handleTap(banner),
                  ),
                );
              },
            ),
          ),
          if (_banners.length > 1) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (var index = 0; index < _banners.length; index++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: _index == index ? 24 : 10,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _index == index
                            ? AppColors.primary
                            : AppColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HomeBannerCard extends StatelessWidget {
  const _HomeBannerCard({required this.banner, required this.onTap});

  final Map<String, dynamic> banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = banner['image_url']?.toString() ?? '';
    final buttonText = banner['button_text']?.toString() ?? '';

    return AppPanel(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                headers: const {'ngrok-skip-browser-warning': 'true'},
                errorBuilder: (context, error, stackTrace) {
                  return Container(color: AppColors.brand);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          banner['title']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                        if ((banner['subtitle'] ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty)
                          Text(
                            banner['subtitle'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (buttonText.trim().isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 120),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: Text(
                        buttonText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardPreview extends StatefulWidget {
  const _CardPreview({required this.addMoneyEnabled, super.key});

  final bool addMoneyEnabled;

  @override
  State<_CardPreview> createState() => _CardPreviewState();
}

class _CardPreviewState extends State<_CardPreview> {
  final _api = AuthApi();
  double _balance = 0;
  bool _showBalance = false;
  bool _balanceLoading = false;
  Timer? _hideBalanceTimer;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  @override
  void dispose() {
    _hideBalanceTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBalance() async {
    await refreshProfile();
  }

  Future<void> refreshProfile() async {
    final store = const SessionStore();
    final session = await store.load();
    if (!mounted) return;
    setState(() {
      _balance = session.userBalance;
    });

    if (session.userEmail.trim().isEmpty) return;
    final result = await _api.profile(email: session.userEmail);
    if (!mounted || !result.ok) return;
    final user = result.data['user'] as Map<String, dynamic>? ?? {};
    final latestBalance =
        double.tryParse(user['balance']?.toString() ?? '') ?? _balance;
    await store.saveProfile(
      userName: user['name']?.toString() ?? session.userName,
      userEmail: user['email']?.toString() ?? session.userEmail,
      userPhone: user['phone']?.toString() ?? '',
      userAddress: user['address']?.toString() ?? session.userAddress,
      userBalance: latestBalance,
    );
    if (!mounted) return;
    setState(() {
      _balance = latestBalance;
    });
  }

  Future<void> _toggleBalance() async {
    _hideBalanceTimer?.cancel();

    if (_showBalance) {
      setState(() => _showBalance = false);
      return;
    }

    setState(() => _balanceLoading = true);
    await refreshProfile();
    if (!mounted) return;
    setState(() {
      _balanceLoading = false;
      _showBalance = true;
    });

    _hideBalanceTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() => _showBalance = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final balance = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppText.t('available_balance'),
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(AppRadius.control),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _balanceLoading ? null : _toggleBalance,
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Center(
                    child: _balanceLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: AppLoader(size: 16),
                          )
                        : Icon(
                            _showBalance
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: AppColors.ink,
                            size: 18,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, .7),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Text(
                _showBalance ? _money(_balance) : '••••••••',
                key: ValueKey(_showBalance),
                maxLines: 1,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (!widget.addMoneyEnabled) {
      return AppPanel(padding: const EdgeInsets.all(12), child: balance);
    }

    return TicketCard(
      behind: AppColors.brand,
      topPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      stubPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      tearHeight: 12,
      top: balance,
      stub: _AddMoneyButton(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const AddMoneyPage())),
      ),
    );
  }

  String _money(double amount) {
    final fixed = amount.toStringAsFixed(2);
    return 'BDT $fixed';
  }
}

class _AddMoneyButton extends StatelessWidget {
  const _AddMoneyButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        height: 40,
        child: FilledButton.icon(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(
            AppText.t('add_money'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
