import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class ExchangePage extends StatefulWidget {
  const ExchangePage({super.key});

  @override
  State<ExchangePage> createState() => _ExchangePageState();
}

class _ExchangePageState extends State<ExchangePage> {
  final _api = AuthApi();
  final _search = TextEditingController();
  List<Map<String, dynamic>> _rates = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await _api.exchangeRates();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _rates = result.ok
          ? List<Map<String, dynamic>>.from(result.data['rates'] as List? ?? [])
          : [];
    });
    if (!result.ok) showAppMessage(context, result.message);
  }

  List<Map<String, dynamic>> get _filteredRates {
    final keyword = _search.text.trim().toLowerCase();
    if (keyword.isEmpty) return _rates;

    return _rates.where((rate) {
      final text = [
        rate['country_name'],
        rate['country_code'],
        rate['currency_code'],
        rate['currency_name'],
      ].join(' ').toLowerCase();
      return text.contains(keyword);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final rates = _filteredRates;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: AppText.t('exchange_rates_title'),
            bottom: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: AppText.t('exchange_search_hint'),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.muted,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              color: AppColors.primary,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  20,
                  16,
                  MediaQuery.paddingOf(context).bottom + 24,
                ),
                children: [
                  AppSectionTitle(
                    AppText.t('exchange_header_title'),
                    trailing: AppStatusTag(
                      label: '${_rates.length}',
                      color: AppColors.brand,
                      textColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(child: AppLoader()),
                    )
                  else if (rates.isEmpty)
                    AppEmptyState(
                      icon: Icons.currency_exchange_rounded,
                      title: AppText.t('exchange_empty'),
                    )
                  else
                    AppPanel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < rates.length; i++) ...[
                            if (i > 0) const Divider(),
                            _ExchangeRateRow(rate: rates[i]),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExchangeRateRow extends StatelessWidget {
  const _ExchangeRateRow({required this.rate});

  final Map<String, dynamic> rate;

  @override
  Widget build(BuildContext context) {
    final currencyCode = rate['currency_code']?.toString() ?? '';
    final currencyName = rate['currency_name']?.toString() ?? '';
    final bdtRate = double.tryParse(rate['bdt_rate']?.toString() ?? '') ?? 0;
    final serviceFee =
        double.tryParse(rate['service_fee']?.toString() ?? '') ?? 0;
    final deliveryTime = rate['delivery_time']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 44,
                width: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Text(
                  rate['country_flag']?.toString().isNotEmpty == true
                      ? rate['country_flag'].toString()
                      : '🏳️',
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rate['country_name']?.toString() ?? 'Country',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$currencyCode ${currencyName.isEmpty ? '' : '• $currencyName'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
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
                    'BDT ${bdtRate.toStringAsFixed(bdtRate < 10 ? 4 : 2)}',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '1 $currencyCode',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine(
            label: AppText.t('service_fee'),
            value: 'BDT ${serviceFee.toStringAsFixed(2)}',
          ),
          const SizedBox(height: 4),
          _InfoLine(
            label: AppText.t('delivery_time'),
            value: deliveryTime.isEmpty ? 'Standard' : deliveryTime,
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
