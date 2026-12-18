import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/features/finance/pages/receipt_page.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class FinanceHistoryTab extends StatefulWidget {
  const FinanceHistoryTab({this.refreshSignal, super.key});

  final ValueListenable<int>? refreshSignal;

  @override
  State<FinanceHistoryTab> createState() => _FinanceHistoryTabState();
}

class _FinanceHistoryTabState extends State<FinanceHistoryTab> {
  final _search = TextEditingController();
  final _api = AuthApi();
  String _filter = 'all';
  bool _loading = true;
  bool _downloadingStatement = false;
  String _message = '';
  List<HistoryItem> _items = [];
  Map<String, int> _summary = const {
    'total': 0,
    'in': 0,
    'out': 0,
    'add_money': 0,
    'recharge': 0,
    'bank_transfer': 0,
    'wallet_withdrawal': 0,
    'drive_offer': 0,
    'pending': 0,
  };

  static const _filters = [
    _HistoryFilter('all', Icons.history_rounded),
    _HistoryFilter('in', Icons.call_received_rounded),
    _HistoryFilter('out', Icons.call_made_rounded),
    _HistoryFilter('add_money', Icons.add_card_rounded),
    _HistoryFilter('recharge', Icons.phone_iphone_rounded),
    _HistoryFilter('bank_transfer', Icons.account_balance_rounded),
    _HistoryFilter('wallet_withdrawal', Icons.account_balance_wallet_rounded),
    _HistoryFilter('drive_offer', Icons.wifi_tethering_rounded),
    _HistoryFilter('pending', Icons.schedule_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    widget.refreshSignal?.addListener(_loadHistory);
    _loadHistory();
  }

  @override
  void didUpdateWidget(covariant FinanceHistoryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal == widget.refreshSignal) return;
    oldWidget.refreshSignal?.removeListener(_loadHistory);
    widget.refreshSignal?.addListener(_loadHistory);
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_loadHistory);
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final session = await const SessionStore().load();
    final email = session.userEmail.trim();

    if (email.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = AppText.t('missing_email');
      });
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _message = '';
      });
    }

    final result = await _api.histories(email: email);
    if (!mounted) return;

    if (!result.ok) {
      setState(() {
        _loading = false;
        _message = result.message;
      });
      return;
    }

    final histories = result.data['histories'] as List<dynamic>? ?? [];
    final summary = result.data['summary'] as Map<String, dynamic>? ?? {};

    setState(() {
      _items = histories
          .whereType<Map<String, dynamic>>()
          .map(HistoryItem.fromJson)
          .toList();
      _summary = {
        'total': _asInt(summary['total']),
        'in': _asInt(summary['in']),
        'out': _asInt(summary['out']),
        'add_money': _asInt(summary['add_money']),
        'recharge': _asInt(summary['recharge']),
        'bank_transfer': _asInt(summary['bank_transfer']),
        'wallet_withdrawal': _asInt(summary['wallet_withdrawal']),
        'drive_offer': _asInt(summary['drive_offer']),
        'pending': _asInt(summary['pending']),
      };
      _loading = false;
    });
  }

  List<HistoryItem> get _visibleItems {
    final query = _search.text.trim().toLowerCase();

    return [
      for (final item in _items)
        if (_matchesFilter(item) && _matchesSearch(item, query)) item,
    ];
  }

  bool _matchesFilter(HistoryItem item) {
    return switch (_filter) {
      'all' => true,
      'in' => item.direction == 'in',
      'out' => item.direction == 'out',
      'add_money' => item.category == 'add_money',
      'recharge' => item.category == 'recharge',
      'bank_transfer' => item.category == 'bank_transfer',
      'wallet_withdrawal' => item.category == 'wallet_withdrawal',
      'drive_offer' => item.category == 'drive_offer',
      'pending' => item.status == 'pending' || item.status == 'processing',
      _ => true,
    };
  }

  bool _matchesSearch(HistoryItem item, String query) {
    if (query.isEmpty) return true;

    return item.title.toLowerCase().contains(query) ||
        item.subtitle.toLowerCase().contains(query) ||
        item.reference.toLowerCase().contains(query) ||
        item.status.toLowerCase().contains(query) ||
        item.category.toLowerCase().contains(query);
  }

  Future<void> _downloadStatement() async {
    final items = List<HistoryItem>.of(_visibleItems);
    if (items.isEmpty) {
      showAppMessage(context, AppText.t('statement_empty'));
      return;
    }

    setState(() => _downloadingStatement = true);
    showAppMessage(context, AppText.t('statement_preparing'));

    try {
      final session = await const SessionStore().load();
      final regularFont = pw.Font.ttf(
        await rootBundle.load('assets/fonts/AnekBangla-Regular.ttf'),
      );
      final boldFont = pw.Font.ttf(
        await rootBundle.load('assets/fonts/AnekBangla-Bold.ttf'),
      );
      final document = pw.Document(
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
      );
      final now = DateTime.now();
      final credits = items
          .where((item) => item.direction == 'in')
          .fold<double>(0, (total, item) => total + item.amount);
      final debits = items
          .where((item) => item.direction == 'out')
          .fold<double>(0, (total, item) => total + item.amount);
      final filterName = _filter == 'all'
          ? 'All transactions'
          : _titleCase(_filter);

      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) => pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 12),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColor.fromInt(0xffd7e4e0)),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Trust Remit',
                      style: pw.TextStyle(
                        color: const PdfColor.fromInt(0xff075e54),
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Transaction Statement',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                pw.Text(
                  _statementDate(now),
                  style: const pw.TextStyle(
                    color: PdfColor.fromInt(0xff52635f),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          footer: (context) => pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(
                color: PdfColor.fromInt(0xff667570),
                fontSize: 8,
              ),
            ),
          ),
          build: (context) => [
            pw.SizedBox(height: 18),
            pw.Text(
              session.userName.trim().isEmpty ? 'User' : session.userName,
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
            ),
            if (session.userEmail.trim().isNotEmpty)
              pw.Text(
                session.userEmail,
                style: const pw.TextStyle(
                  color: PdfColor.fromInt(0xff52635f),
                  fontSize: 10,
                ),
              ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Statement scope: $filterName',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.SizedBox(height: 18),
            pw.Row(
              children: [
                _statementSummaryCard('Transactions', '${items.length}'),
                pw.SizedBox(width: 8),
                _statementSummaryCard('Total credit', _money(credits)),
                pw.SizedBox(width: 8),
                _statementSummaryCard('Total debit', _money(debits)),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(
                color: const PdfColor.fromInt(0xffd7e4e0),
                width: 0.6,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xff075e54),
              ),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 7.5),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 6,
              ),
              columnWidths: const {
                0: pw.FlexColumnWidth(1.15),
                1: pw.FlexColumnWidth(1.25),
                2: pw.FlexColumnWidth(1.8),
                3: pw.FlexColumnWidth(1.1),
                4: pw.FlexColumnWidth(1.1),
              },
              headers: const ['Date', 'Reference', 'Transaction', 'Status', 'Amount'],
              data: [
                for (final item in items)
                  [
                    _statementDate(item.createdAt),
                    item.reference,
                    item.title,
                    _titleCase(item.status),
                    '${item.direction == 'in' ? '+' : '-'}${_money(item.amount)}',
                  ],
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'This statement was generated electronically by Trust Remit.',
              style: const pw.TextStyle(
                color: PdfColor.fromInt(0xff667570),
                fontSize: 8,
              ),
            ),
          ],
        ),
      );

      final bytes = Uint8List.fromList(await document.save());
      final path = await FilePicker.platform.saveFile(
        dialogTitle: AppText.t('statement_download'),
        fileName: 'trust-remit-statement-${_fileDate(now)}.pdf',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );

      if (!mounted) return;
      showAppMessage(
        context,
        path == null
            ? AppText.t('statement_cancelled')
            : AppText.t('statement_saved'),
      );
    } catch (_) {
      if (!mounted) return;
      showAppMessage(context, AppText.t('statement_failed'));
    } finally {
      if (mounted) setState(() => _downloadingStatement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;

    return ColoredBox(
      color: AppColors.paper,
      child: Column(
        children: [
          AppPageHeader(
            showBack: false,
            title: AppText.t('history_title'),
            subtitle: 'Track all transfers, top-ups, and payouts',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppHeaderButton(
                  icon: Icons.download_rounded,
                  tooltip: AppText.t('statement_download'),
                  onTap: _downloadingStatement ? null : _downloadStatement,
                ),
                const SizedBox(width: 8),
                AppHeaderButton(
                  icon: Icons.sync_rounded,
                  onTap: _loading ? null : _loadHistory,
                ),
              ],
            ),
            bottom: _SearchBox(
              controller: _search,
              hint: AppText.t('history_search_hint'),
            ),
          ),
          _FilterBar(
            filters: _filters,
            selected: _filter,
            onSelected: (key) => setState(() => _filter = key),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadHistory,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _SummaryStrip(summary: _summary),
                  const SizedBox(height: 20),
                  if (_loading)
                    const _HistoryLoader()
                  else if (_message.isNotEmpty)
                    _EmptyHistory(
                      title: AppText.t('history_not_loaded'),
                      body: _message,
                    )
                  else if (items.isEmpty)
                    _EmptyHistory(
                      title: AppText.t('history_empty'),
                      body: AppText.t('history_empty_body'),
                    )
                  else
                    _HistoryTimeline(items: items),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

/// Four counts side by side in one ruled panel.
class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.summary});

  final Map<String, int> summary;

  @override
  Widget build(BuildContext context) {
    final cells = [
      _SummaryCell(
        AppText.t('history_total'),
        summary['total'] ?? 0,
        Icons.receipt_long_rounded,
      ),
      _SummaryCell(
        AppText.t('history_in'),
        summary['in'] ?? 0,
        Icons.call_received_rounded,
      ),
      _SummaryCell(
        AppText.t('history_out'),
        summary['out'] ?? 0,
        Icons.call_made_rounded,
      ),
      _SummaryCell(
        AppText.t('history_pending'),
        summary['pending'] ?? 0,
        Icons.schedule_rounded,
      ),
    ];

    return AppPanel(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < cells.length; index++) ...[
              if (index != 0)
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.line,
                ),
              Expanded(child: cells[index]),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell(this.label, this.value, this.icon);

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(height: 8),
          Text(
            value.toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.brand),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}

/// Underlined filter tabs on a white strip below the header.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<_HistoryFilter> filters;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              for (final filter in filters)
                _FilterTab(
                  filter: filter,
                  selected: filter.key == selected,
                  onTap: () => onSelected(filter.key),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final _HistoryFilter filter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.muted;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(filter.icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              AppText.t('history_filter_${filter.key}'),
              style: TextStyle(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTimeline extends StatelessWidget {
  const _HistoryTimeline({required this.items});

  final List<HistoryItem> items;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<HistoryItem>>{};
    for (final item in items) {
      groups.putIfAbsent(_groupLabel(item.createdAt), () => []).add(item);
    }

    return Column(
      children: [
        for (final entry in groups.entries)
          _HistorySection(label: entry.key, items: entry.value),
      ],
    );
  }

  String _groupLabel(DateTime? date) {
    if (date == null) return AppText.t('history_recent');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(date.year, date.month, date.day);
    final difference = today.difference(itemDay).inDays;
    if (difference == 0) return AppText.t('history_today');
    if (difference == 1) return AppText.t('history_yesterday');
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.label, required this.items});

  final String label;
  final List<HistoryItem> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          AppPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var index = 0; index < items.length; index++) ...[
                  _HistoryTile(item: items[index]),
                  if (index != items.length - 1) const Divider(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item});

  final HistoryItem item;

  @override
  Widget build(BuildContext context) {
    final out = item.direction == 'out';
    final amountColor = out ? AppColors.ink : AppColors.success;

    return InkWell(
      onTap: () => _showDetails(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIconBox(
              icon: _icon(),
              color: _iconBackground(),
              iconColor: _iconColor(),
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.subtitle} • ${_timeText(item.createdAt)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${out ? '-' : '+'}${_money(item.amount)}',
                  style: TextStyle(
                    color: amountColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                _StatusTag(status: item.status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.paper,
      builder: (context) => _HistoryDetailsSheet(item: item),
    );
  }

  IconData _icon() {
    return switch (item.category) {
      'add_money' => Icons.add_card_rounded,
      'recharge' => Icons.phone_iphone_rounded,
      'bank_transfer' => Icons.account_balance_rounded,
      'wallet_withdrawal' => Icons.account_balance_wallet_rounded,
      'transfer' =>
        item.direction == 'in'
            ? Icons.call_received_rounded
            : Icons.call_made_rounded,
      'bill' => Icons.receipt_long_rounded,
      _ => Icons.account_balance_wallet_rounded,
    };
  }

  Color _iconColor() {
    if (item.status == 'pending' || item.status == 'processing') {
      return AppColors.warning;
    }
    if (item.status == 'failed' || item.status == 'cancelled') {
      return AppColors.danger;
    }
    return item.direction == 'in' ? AppColors.success : AppColors.brand;
  }

  Color _iconBackground() {
    if (item.status == 'pending' || item.status == 'processing') {
      return AppColors.warningSoft;
    }
    if (item.status == 'failed' || item.status == 'cancelled') {
      return AppColors.dangerSoft;
    }
    return item.direction == 'in' ? AppColors.successSoft : AppColors.paper;
  }
}

/// Transaction receipt: the amount on the slip, the details on the stub.
class _HistoryDetailsSheet extends StatelessWidget {
  const _HistoryDetailsSheet({required this.item});

  final HistoryItem item;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: TicketCard(
          top: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _StatusTag(status: item.status),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                AppText.t('amount'),
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              Text(
                _money(item.amount),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ],
          ),
          stub: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailRow(
                label: AppText.t('transaction_id'),
                value: item.reference,
              ),
              _DetailRow(
                label: AppText.t('history_type'),
                value: _titleCase(item.category),
              ),
              _DetailRow(
                label: AppText.t('history_direction'),
                value: _titleCase(item.direction),
              ),
              _DetailRow(
                label: AppText.t('history_date'),
                value: _dateText(item.createdAt),
              ),
              if ((item.meta['operator'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('operator'),
                  value: item.meta['operator'].toString(),
                ),
              if ((item.meta['mobile_number'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('mobile_number'),
                  value: item.meta['mobile_number'].toString(),
                ),
              if ((item.meta['bank_name'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('select_bank'),
                  value: item.meta['bank_name'].toString(),
                ),
              if ((item.meta['wallet_provider'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('wallet_withdrawal_title'),
                  value: item.meta['wallet_provider'].toString(),
                ),
              if ((item.meta['wallet_number'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('wallet_number'),
                  value: item.meta['wallet_number'].toString(),
                ),
              if ((item.meta['account_name'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('account_holder_name'),
                  value: item.meta['account_name'].toString(),
                ),
              if ((item.meta['account_number'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('bank_account_number'),
                  value: item.meta['account_number'].toString(),
                ),
              if ((item.meta['admin_note'] ?? '').toString().isNotEmpty)
                _DetailRow(
                  label: AppText.t('history_note'),
                  value: item.meta['admin_note'].toString(),
                ),
              const SizedBox(height: 16),
              if (item.status == 'successful') ...[
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReceiptPage(
                          type: item.category,
                          transactionId: item.reference,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.receipt_long_rounded),
                  label: const Text('View Receipt'),
                ),
                const SizedBox(height: 10),
              ],
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(AppText.t('done')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w500,
              ),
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
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final pending = status == 'pending' || status == 'processing';
    final failed = status == 'failed' || status == 'cancelled';

    return AppStatusTag(
      label: _titleCase(status),
      color: pending
          ? AppColors.warningSoft
          : failed
          ? AppColors.dangerSoft
          : AppColors.successSoft,
      textColor: pending
          ? AppColors.warning
          : failed
          ? AppColors.danger
          : AppColors.success,
    );
  }
}

class _HistoryLoader extends StatelessWidget {
  const _HistoryLoader();

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var index = 0; index < 4; index++) ...[
            if (index != 0) const Divider(),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                children: [
                  _LoaderBlock(width: 40, height: 40),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LoaderBlock(width: 140, height: 12),
                        SizedBox(height: 8),
                        _LoaderBlock(width: 90, height: 10),
                      ],
                    ),
                  ),
                  SizedBox(width: 12),
                  _LoaderBlock(width: 64, height: 14),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LoaderBlock extends StatelessWidget {
  const _LoaderBlock({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(icon: Icons.history_rounded, title: title, body: body);
  }
}

class HistoryItem {
  const HistoryItem({
    required this.id,
    required this.reference,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.direction,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.meta,
  });

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id']?.toString() ?? '',
      reference: json['reference']?.toString() ?? '-',
      title: json['title']?.toString() ?? 'Transaction',
      subtitle: json['subtitle']?.toString() ?? '',
      category: json['category']?.toString() ?? 'other',
      direction: json['direction']?.toString() ?? 'out',
      amount: _asDouble(json['amount']),
      status: json['status']?.toString() ?? 'pending',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      meta: (json['meta'] as Map<String, dynamic>?) ?? const {},
    );
  }

  final String id;
  final String reference;
  final String title;
  final String subtitle;
  final String category;
  final String direction;
  final double amount;
  final String status;
  final DateTime? createdAt;
  final Map<String, dynamic> meta;
}

class _HistoryFilter {
  const _HistoryFilter(this.key, this.icon);

  final String key;
  final IconData icon;
}

double _asDouble(dynamic value) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _money(double amount) {
  final hasDecimal = amount % 1 != 0;
  return 'BDT ${amount.toStringAsFixed(hasDecimal ? 2 : 0)}';
}

String _timeText(DateTime? date) {
  if (date == null) return AppText.t('history_recent');
  final hour = date.hour > 12
      ? date.hour - 12
      : date.hour == 0
      ? 12
      : date.hour;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String _dateText(DateTime? date) {
  if (date == null) return AppText.t('history_recent');
  return '${date.day}/${date.month}/${date.year} ${_timeText(date)}';
}

String _titleCase(String value) {
  return value
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

pw.Widget _statementSummaryCard(String label, String value) {
  return pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xffeef6f3),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              color: PdfColor.fromInt(0xff52635f),
              fontSize: 8,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    ),
  );
}

String _statementDate(DateTime? date) {
  if (date == null) return '-';
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day/$month/${date.year} $hour:$minute';
}

String _fileDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
