import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/features/finance/pages/beneficiaries_page.dart';
import 'package:flutter_apps/src/features/auth/login_page.dart';
import 'package:flutter_apps/src/features/finance/pages/live_chat_page.dart';
import 'package:flutter_apps/src/features/finance/pages/notification_center_page.dart';
import 'package:flutter_apps/src/features/finance/pages/personal_information_page.dart';
import 'package:flutter_apps/src/features/finance/pages/referral_page.dart';
import 'package:flutter_apps/src/features/finance/pages/security_settings_page.dart';
import 'package:flutter_apps/src/services/push_notification_service.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/shared/widgets/auth_shell.dart';

class FinanceSettingsTab extends StatefulWidget {
  const FinanceSettingsTab({required this.name, super.key});

  final String name;

  @override
  State<FinanceSettingsTab> createState() => _FinanceSettingsTabState();
}

class _FinanceSettingsTabState extends State<FinanceSettingsTab> {
  late Future<AppSession> _sessionFuture;
  static const MethodChannel _linkChannel = MethodChannel(
    'city_go_remit/links',
  );
  static const String _privacyPolicyUrl =
      'https://citygoremit.shop/privacy-policy';
  static const String _dataDeletionUrl =
      'https://citygoremit.shop/data-deletion';
  static const String _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.sohojit.city.go.remit';

  @override
  void initState() {
    super.initState();
    _sessionFuture = const SessionStore().load();
  }

  void _refreshSession() {
    setState(() => _sessionFuture = const SessionStore().load());
  }

  Future<void> _openExternalUrl(String url) async {
    try {
      final opened = await _linkChannel.invokeMethod<bool>('openUrl', {
        'url': url,
      });
      if (opened == true || !mounted) return;
    } catch (_) {
      if (!mounted) return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open this link. Please try again.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppSession>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        final session = snapshot.data;
        final displayName = (session?.userName.trim().isNotEmpty ?? false)
            ? session!.userName
            : widget.name;

        return ColoredBox(
          color: AppColors.paper,
          child: Column(
            children: [
              _ProfileHeader(
                name: displayName,
                email: session?.userEmail ?? '',
                phone: session?.userPhone ?? '',
                address: session?.userAddress ?? '',
                onNotificationTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationCenterPage(),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    _SettingsSection(
                      title: AppText.t('account'),
                      grid: true,
                      children: [
                        _SettingsTile(
                          compact: true,
                          icon: Icons.person_rounded,
                          title: AppText.t('personal_information'),
                          subtitle: AppText.t('personal_information_subtitle'),
                          onTap: session == null
                              ? null
                              : () async {
                                  final updated = await Navigator.of(context)
                                      .push<bool>(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              PersonalInformationPage(
                                                session: session,
                                              ),
                                        ),
                                      );
                                  if (updated == true) _refreshSession();
                                },
                        ),
                        _SettingsTile(
                          compact: true,
                          icon: Icons.lock_rounded,
                          title: AppText.t('security_settings'),
                          subtitle: AppText.t('security_settings_subtitle'),
                          onTap: session == null
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        SecuritySettingsPage(session: session),
                                  ),
                                ),
                        ),
                        _SettingsTile(
                          compact: true,
                          icon: Icons.credit_card_rounded,
                          title: 'Saved Beneficiaries',
                          subtitle: 'Manage recharge, bill and bank receivers',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const BeneficiariesPage(),
                            ),
                          ),
                        ),
                        _SettingsTile(
                          compact: true,
                          icon: Icons.group_add_rounded,
                          title: 'Refer & Earn',
                          subtitle: 'Invite friends and track reward balance',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ReferralPage(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    _SettingsSection(
                      title: AppText.t('preferences'),
                      children: [
                        _SettingsTile(
                          icon: Icons.notifications_rounded,
                          title: AppText.t('notifications'),
                          subtitle: AppText.t('notifications_subtitle'),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationCenterPage(),
                            ),
                          ),
                        ),
                        _SettingsTile(
                          icon: Icons.chat_bubble_rounded,
                          title: AppText.t('live_chat'),
                          subtitle: AppText.t('chat_header'),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LiveChatPage(),
                            ),
                          ),
                        ),
                        _SettingsTile(
                          icon: Icons.language_rounded,
                          title: AppText.t('language'),
                          subtitle: AppText.languageName,
                          onTap: () => _showLanguageSheet(context),
                        ),
                      ],
                    ),
                    _SettingsSection(
                      title: 'Support & legal',
                      children: [
                        _SettingsTile(
                          icon: Icons.privacy_tip_rounded,
                          title: 'Privacy Policy',
                          subtitle: 'How your data is collected and protected',
                          onTap: () => _openExternalUrl(_privacyPolicyUrl),
                        ),
                        _SettingsTile(
                          icon: Icons.delete_outline_rounded,
                          title: 'Data Deletion Request',
                          subtitle:
                              'Request account and personal data deletion',
                          onTap: () => _openExternalUrl(_dataDeletionUrl),
                        ),
                        _SettingsTile(
                          icon: Icons.info_rounded,
                          title: 'About Us',
                          subtitle: 'Learn more about TrustRemit',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AboutUsPage(),
                            ),
                          ),
                        ),
                        _SettingsTile(
                          icon: Icons.star_rate_rounded,
                          title: 'Rate TrustRemit',
                          subtitle: 'Share your feedback and rating',
                          onTap: () => _openExternalUrl(_playStoreUrl),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _showLogoutSheet(context),
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(AppText.t('sign_out')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.danger),
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showLogoutSheet(BuildContext context) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => const _LogoutSheet(),
    );

    if (confirmed != true || !context.mounted) return;

    await PushNotificationService.instance.unregisterCurrentToken();
    await const SessionStore().signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => LoginPage()),
      (route) => false,
    );
  }

  Future<void> _showLanguageSheet(BuildContext context) async {
    final selected = await showModalBottomSheet<AppLanguage>(
      context: context,
      builder: (context) => const _LanguageSheet(),
    );

    if (selected == null) return;
    await AppLanguageController.setLanguage(selected);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AppText.t('language_updated'))));
  }
}

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        children: [
          const AppPageHeader(title: 'About Us', bottom: _AboutHero()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              children: const [
                AppPanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _AboutCard(
                        icon: Icons.account_balance_wallet_rounded,
                        title: 'What We Do',
                        body:
                            'TrustRemit helps users manage digital wallet balance, add money, recharge, bill payments, bank transfers, wallet withdrawals, offers and support from one simple app.',
                      ),
                      Divider(),
                      _AboutCard(
                        icon: Icons.verified_user_rounded,
                        title: 'Our Promise',
                        body:
                            'We focus on secure account access, clear transaction history, professional support and a smooth mobile-first experience for everyday financial services.',
                      ),
                      Divider(),
                      _AboutCard(
                        icon: Icons.support_agent_rounded,
                        title: 'Support',
                        body:
                            'If you need help, use Live Chat inside the app. Our support team can assist with account, payment, transaction and privacy requests.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo and tagline, sitting inside the slate header.
class _AboutHero extends StatelessWidget {
  const _AboutHero();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        AppLogoMark(size: 60),
        SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TrustRemit',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Secure digital finance services.',
                style: TextStyle(color: AppColors.onBrandMuted, height: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(color: AppColors.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _LogoutSheet extends StatelessWidget {
  const _LogoutSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: AppIconBox(icon: Icons.logout_rounded),
            ),
            const SizedBox(height: 14),
            Text(
              AppText.t('logout_title'),
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppText.t('logout_body'),
              style: const TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(AppText.t('sign_out')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(AppText.t('cancel')),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppText.t('select_language'),
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            AppPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final language in AppLanguage.values) ...[
                    _LanguageTile(language: language),
                    if (language != AppLanguage.values.last) const Divider(),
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

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final selected = AppLanguageController.current == language;
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      child: ListTile(
        onTap: () => Navigator.of(context).pop(language),
        title: Text(
          language.nativeName,
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          language.englishName,
          style: const TextStyle(color: AppColors.muted),
        ),
        trailing: Icon(
          selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_off_rounded,
          color: selected ? AppColors.primary : AppColors.hint,
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.onNotificationTap,
  });

  final String name;
  final String email;
  final String phone;
  final String address;
  final VoidCallback onNotificationTap;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? 'U'
        : name.trim().substring(0, 1).toUpperCase();

    return AppPageHeader(
      showBack: false,
      title: name,
      subtitle: email.isEmpty ? AppText.t('email_not_set') : email,
      trailing: AppHeaderButton(
        icon: Icons.notifications_rounded,
        onTap: onNotificationTap,
      ),
      bottom: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.danger,
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProfileInfoRow(
                  icon: Icons.phone_rounded,
                  value: phone.isEmpty ? AppText.t('phone_not_set') : phone,
                ),
                const SizedBox(height: 6),
                _ProfileInfoRow(
                  icon: Icons.location_on_rounded,
                  value: address.isEmpty
                      ? AppText.t('address_not_set')
                      : address,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.onBrandMuted, size: 17),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.children,
    this.grid = false,
  });

  final String title;
  final List<Widget> children;
  final bool grid;

  /// Shared strings such as `account` are stored in capitals; show them in
  /// sentence case. Bangla has no letter case, so it is unaffected.
  String get _heading => title.isEmpty
      ? title
      : '${title[0].toUpperCase()}${title.substring(1).toLowerCase()}';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppSectionTitle(_heading),
          ),
          if (grid)
            for (var index = 0; index < children.length; index += 2) ...[
              if (index != 0) const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: children[index]),
                    const SizedBox(width: 10),
                    Expanded(
                      child: index + 1 < children.length
                          ? children[index + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ]
          else
            AppPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var index = 0; index < children.length; index++) ...[
                    if (index != 0) const Divider(),
                    children[index],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return AppPanel(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.panel),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconBox(icon: icon, size: 40),
                const SizedBox(height: 14),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: AppColors.brand, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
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
