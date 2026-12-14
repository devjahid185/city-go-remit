import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class FinanceTopBar extends StatelessWidget {
  const FinanceTopBar({
    required this.title,
    this.showMenu = false,
    this.onChatTap,
    this.onNotificationTap,
    super.key,
  });

  final String title;
  final bool showMenu;
  final VoidCallback? onChatTap;
  final VoidCallback? onNotificationTap;

  @override
  Widget build(BuildContext context) {
    return AppPageHeader(
      title: showMenu ? title : 'TrustRemit',
      showBack: false,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onChatTap != null) ...[
            AppHeaderButton(
              icon: Icons.support_agent_rounded,
              tooltip: 'Live Chat',
              onTap: onChatTap,
            ),
            const SizedBox(width: 8),
          ],
          AppHeaderButton(
            icon: Icons.notifications_none_rounded,
            onTap: onNotificationTap,
          ),
        ],
      ),
    );
  }
}
