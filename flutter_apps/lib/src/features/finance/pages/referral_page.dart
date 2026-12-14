import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class ReferralPage extends StatelessWidget {
  const ReferralPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppSession>(
      future: const SessionStore().load(),
      builder: (context, snapshot) {
        final session = snapshot.data;
        final code = session?.referralCode ?? '';
        final bonus = (session?.referralBonusEarned ?? 0).toStringAsFixed(2);

        return Scaffold(
          backgroundColor: AppColors.paper,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppPageHeader(title: 'Refer & Earn'),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    20,
                    16,
                    MediaQuery.paddingOf(context).bottom + 24,
                  ),
                  children: [
                    const Text(
                      'Invite friends to TrustRemit',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Share your code. When your friend creates an account, referral rewards will be added automatically if admin keeps the campaign active.',
                      style: TextStyle(color: AppColors.muted, height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    TicketCard(
                      top: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your Referral Code',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            code.isEmpty ? 'Not available yet' : code,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 28,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      stub: FilledButton.icon(
                        onPressed: code.isEmpty
                            ? null
                            : () async {
                                await Clipboard.setData(
                                  ClipboardData(text: code),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Referral code copied.'),
                                    ),
                                  );
                                }
                              },
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copy Invite Code'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppPanel(
                      child: Row(
                        children: [
                          const AppIconBox(
                            icon: Icons.savings_rounded,
                            color: AppColors.successSoft,
                            iconColor: AppColors.success,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Total referral bonus earned',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'BDT $bonus',
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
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
      },
    );
  }
}
