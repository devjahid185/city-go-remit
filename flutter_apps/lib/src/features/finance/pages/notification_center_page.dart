import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class NotificationCenterPage extends StatefulWidget {
  const NotificationCenterPage({super.key});

  @override
  State<NotificationCenterPage> createState() => _NotificationCenterPageState();
}

class _NotificationCenterPageState extends State<NotificationCenterPage> {
  final _api = AuthApi();
  List<dynamic> _items = [];
  bool _loading = true;
  String _message = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final session = await const SessionStore().load();
    final result = await _api.notifications(email: session.userEmail);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _message = result.message;
      _items = result.data['notifications']?['data'] as List<dynamic>? ?? [];
    });
    if (result.ok) {
      await _api.markNotificationsRead(email: session.userEmail);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppPageHeader(title: 'Notifications'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: AppLoader())
                  : _items.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        AppEmptyState(
                          icon: Icons.notifications_none_rounded,
                          title: 'No notifications yet',
                          body: _message,
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom + 24,
                      ),
                      itemBuilder: (context, index) {
                        final item = _items[index] as Map<String, dynamic>;
                        return _NotificationTile(item: item);
                      },
                      separatorBuilder: (context, index) => const Divider(),
                      itemCount: _items.length,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final read = item['read_at'] != null;
    return Container(
      color: read ? AppColors.surface : AppColors.primarySoft,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 7),
            decoration: BoxDecoration(
              color: read ? AppColors.line : AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title']?.toString() ?? 'Notification',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 15.5,
                    fontWeight: read ? FontWeight.w600 : FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item['body']?.toString() ?? '',
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 8),
                Text(
                  item['created_at']?.toString() ?? '',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
