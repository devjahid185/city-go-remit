import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({
    required this.type,
    required this.transactionId,
    super.key,
  });

  final String type;
  final String transactionId;

  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  final _api = AuthApi();
  Map<String, dynamic>? _receipt;
  String _email = '';
  String _message = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final session = await const SessionStore().load();
    final result = await _api.receipt(
      type: widget.type,
      transactionId: widget.transactionId,
      email: session.userEmail,
    );
    if (!mounted) return;
    setState(() {
      _email = session.userEmail;
      _message = result.message;
      _receipt = result.data['receipt'] as Map<String, dynamic>?;
      _loading = false;
    });
  }

  Future<void> _copyLink() async {
    final link = _api.receiptUrl(
      type: widget.type,
      transactionId: widget.transactionId,
      email: _email,
    );
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Receipt link copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppPageHeader(title: 'Receipt'),
          Expanded(
            child: _loading
                ? const Center(child: AppLoader())
                : _receipt == null
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      AppEmptyState(
                        icon: Icons.receipt_long_rounded,
                        title: _message,
                      ),
                    ],
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(16, 20, 16, bottomPadding),
                    children: [
                      _buildSlip(),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _copyLink,
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text(
                          'Copy Shareable Receipt Link',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlip() {
    return TicketCard(
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TrustRemit',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _receipt!['title']?.toString() ?? 'Transaction Receipt',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _receipt!['amount_text']?.toString() ?? '',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          AppStatusTag(label: _receipt!['status']?.toString() ?? ''),
        ],
      ),
      stub: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ReceiptRow(
            label: 'Transaction ID',
            value: _receipt!['transaction_id']?.toString() ?? '-',
          ),
          _ReceiptRow(
            label: 'Email',
            value: _receipt!['email']?.toString() ?? '-',
          ),
          _ReceiptRow(
            label: 'Date',
            value: _receipt!['date']?.toString() ?? '-',
          ),
          ...((_receipt!['details'] as Map<String, dynamic>? ?? {}).entries.map(
            (entry) =>
                _ReceiptRow(label: entry.key, value: entry.value.toString()),
          )),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
