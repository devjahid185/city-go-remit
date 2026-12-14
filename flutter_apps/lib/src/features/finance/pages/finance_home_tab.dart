import 'dart:async';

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
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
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
      _serviceSettings = settings['services'] as Map<String, dynamic>? ?? {};
    });
  }

  bool _serviceEnabled(String key) {
    final item = _serviceSettings[key];
    if (item is Map<String, dynamic>) {
      return item['enabled'] != false;
    }
    return true;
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
              if (start > 0) const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: 10),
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

class _PrayerScheduleSectionState extends State<_PrayerScheduleSection> {
  final _service = const PrayerScheduleService();
  PrayerSchedule? _schedule;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final schedule = await _service.loadToday();
    if (!mounted) return;
    setState(() {
      _schedule = schedule;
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
        const SizedBox(height: 4),
        Text(
          _locationText(schedule),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        if (schedule?.dateLabel.isNotEmpty ?? false)
          Text(
            schedule!.dateLabel,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        const SizedBox(height: 12),
        AppPanel(
          padding: EdgeInsets.zero,
          child: _loading
              ? const _PrayerLoadingGrid()
              : schedule == null
              ? _PrayerUnavailable(onRetry: _load)
              : _PrayerTimeGrid(schedule: schedule),
        ),
      ],
    );
  }

  String _locationText(PrayerSchedule? schedule) {
    if (schedule == null) return AppText.t('detecting_location');
    final location = schedule.location;
    return '${location.flag} ${location.addressHint}';
  }
}

class _PrayerTimeGrid extends StatelessWidget {
  const _PrayerTimeGrid({required this.schedule});

  final PrayerSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final activeIndex = schedule.activePrayerIndex;

    return Column(
      children: [
        for (var index = 0; index < schedule.prayers.length; index++) ...[
          if (index > 0) const Divider(),
          _row(
            schedule.prayers[index].name,
            schedule.prayers[index].time,
            index == activeIndex,
          ),
        ],
      ],
    );
  }

  Widget _row(String name, String time, bool active) {
    return Container(
      color: active ? AppColors.brand : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: active ? AppColors.primary : AppColors.line,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppText.t('prayer_${name.toLowerCase()}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: active ? Colors.white : AppColors.ink,
                fontSize: 15,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            time,
            style: TextStyle(
              color: active ? Colors.white : AppColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerLoadingGrid extends StatelessWidget {
  const _PrayerLoadingGrid();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 6; index++) ...[
          if (index > 0) const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                _PrayerPlaceholderBar(width: 90),
                Spacer(),
                _PrayerPlaceholderBar(width: 54),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PrayerPlaceholderBar extends StatelessWidget {
  const _PrayerPlaceholderBar({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 14,
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
    );
  }
}

class _PrayerUnavailable extends StatelessWidget {
  const _PrayerUnavailable({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppText.t('prayer_unavailable'),
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(AppText.t('retry'))),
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

    // Room for the artwork plus a caption that grows with the text scale.
    final height = 112 + MediaQuery.textScalerOf(context).scale(66);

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
                style: const TextStyle(color: AppColors.muted, fontSize: 14),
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
                  width: 40,
                  height: 40,
                  child: Center(
                    child: _balanceLoading
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: AppLoader(size: 18),
                          )
                        : Icon(
                            _showBalance
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: AppColors.ink,
                            size: 20,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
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
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (!widget.addMoneyEnabled) {
      return AppPanel(padding: const EdgeInsets.all(18), child: balance);
    }

    return TicketCard(
      behind: AppColors.brand,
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
    return FilledButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(
        AppText.t('add_money'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
