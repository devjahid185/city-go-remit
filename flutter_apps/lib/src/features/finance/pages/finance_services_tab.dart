import 'package:flutter/material.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/features/finance/pages/bank_transfer_page.dart';
import 'package:flutter_apps/src/features/finance/pages/bill_payment_page.dart';
import 'package:flutter_apps/src/features/finance/pages/drive_offer_page.dart';
import 'package:flutter_apps/src/features/finance/pages/exchange_page.dart';
import 'package:flutter_apps/src/features/finance/pages/mobile_recharge_page.dart';
import 'package:flutter_apps/src/features/finance/pages/notification_center_page.dart';
import 'package:flutter_apps/src/features/finance/pages/wallet_withdrawal_page.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/link_launcher.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class FinanceServicesTab extends StatefulWidget {
  const FinanceServicesTab({super.key});

  @override
  State<FinanceServicesTab> createState() => _FinanceServicesTabState();
}

class _FinanceServicesTabState extends State<FinanceServicesTab> {
  final _api = AuthApi();
  String _youtubeUrl = '';
  String _telegramUrl = '';
  Map<String, dynamic> _serviceSettings = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final result = await _api.appSettings();
    if (!mounted || !result.ok) return;
    final settings = result.data['settings'] as Map<String, dynamic>? ?? {};
    setState(() {
      _youtubeUrl = settings['youtube_url']?.toString() ?? '';
      _telegramUrl = settings['telegram_url']?.toString() ?? '';
      _serviceSettings = settings['services'] as Map<String, dynamic>? ?? {};
    });
  }

  Future<void> _openLink(String url, String label) async {
    final opened = await const LinkLauncher().open(url);
    if (opened || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppText.t('social_link_unavailable').replaceFirst(':name', label),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = [
      _ServiceItem(
        key: 'mobile_recharge',
        icon: Icons.phone_iphone_rounded,
        label: AppText.t('mobile_recharge'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MobileRechargePage())),
      ),
      _ServiceItem(
        key: 'drive_offer',
        icon: Icons.wifi_tethering_rounded,
        label: AppText.t('drive_offer'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const DriveOfferPage())),
      ),
      _ServiceItem(
        key: 'bill_payment',
        icon: Icons.receipt_long_rounded,
        label: AppText.t('bill_payment'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const BillPaymentPage())),
      ),
      _ServiceItem(
        key: 'bank_transfer',
        icon: Icons.account_balance_rounded,
        label: AppText.t('bank_transfer'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const BankTransferPage())),
      ),
      _ServiceItem(
        key: 'wallet_withdrawal',
        icon: Icons.account_balance_wallet_rounded,
        label: AppText.t('wallet_withdrawal'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const WalletWithdrawalPage())),
      ),
      _ServiceItem(
        key: 'exchange',
        icon: Icons.currency_exchange_rounded,
        label: AppText.t('exchange'),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const ExchangePage())),
      ),
      _ServiceItem(
        key: 'youtube',
        icon: Icons.play_circle_fill_rounded,
        label: AppText.t('youtube'),
        onTap: () => _openLink(_youtubeUrl, 'YouTube'),
      ),
      _ServiceItem(
        key: 'telegram',
        icon: Icons.telegram_rounded,
        label: AppText.t('telegram'),
        onTap: () => _openLink(_telegramUrl, 'Telegram'),
      ),
    ].where((service) => _serviceEnabled(service.key)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: 'Services',
          subtitle: 'Everything you need for transfers and payments',
          showBack: false,
          trailing: AppHeaderButton(
            icon: Icons.notifications_none_rounded,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationCenterPage()),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              AppSectionTitle(AppText.t('all_services')),
              const SizedBox(height: 12),
              if (services.isNotEmpty)
                AppPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < services.length; i++) ...[
                        if (i > 0) const Divider(indent: 70),
                        _ServiceRow(service: services[i]),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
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

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.service});

  final _ServiceItem service;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: service.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            AppIconBox(icon: service.icon, size: 42),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                service.label.replaceAll('\n', ' '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: AppColors.hint),
          ],
        ),
      ),
    );
  }
}

class _ServiceItem {
  const _ServiceItem({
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
