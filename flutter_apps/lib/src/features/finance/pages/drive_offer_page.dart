import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_language.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/meta_app_events_service.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';
import 'package:flutter_apps/src/shared/widgets/app_button.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';
import 'package:flutter_apps/src/shared/widgets/app_text_field.dart';

class DriveOfferPage extends StatefulWidget {
  const DriveOfferPage({super.key});

  @override
  State<DriveOfferPage> createState() => _DriveOfferPageState();
}

class _DriveOfferPageState extends State<DriveOfferPage>
    with SingleTickerProviderStateMixin {
  final _api = AuthApi();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  late final TabController _tabController;
  AppSession? _session;
  List<Map<String, dynamic>> _offers = [];
  Map<String, dynamic>? _selectedOffer;
  bool _loading = true;
  bool _submitting = false;
  bool _otpSent = false;

  static const _operators = [
    'Grameenphone',
    'Robi',
    'Airtel',
    'Banglalink',
    'Teletalk',
  ];

  String? get _numberOperator => _detectOperator(_phone.text);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _operators.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    _phone.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {
      _selectedOffer = null;
      _otpSent = false;
      _otp.clear();
    });
  }

  Future<void> _load() async {
    final session = await const SessionStore().load();
    final result = await _api.driveOffers();
    if (!mounted) return;
    setState(() {
      _session = session;
      _loading = false;
      _offers = result.ok
          ? List<Map<String, dynamic>>.from(
              result.data['offers'] as List? ?? [],
            )
          : [];
    });
    if (!result.ok) showAppMessage(context, result.message);
  }

  Future<void> _submit() async {
    final email = _session?.userEmail ?? '';
    final offer = _selectedOffer;
    final number = _onlyDigits(_phone.text);
    final detectedOperator = _numberOperator;

    if (email.trim().isEmpty) {
      showAppMessage(context, AppText.t('missing_recharge_email'));
      return;
    }
    if (offer == null) {
      showAppMessage(context, AppText.t('select_drive_offer'));
      return;
    }
    if (number.length != 11 || detectedOperator == null) {
      showAppMessage(context, AppText.t('invalid_mobile_number'));
      return;
    }
    if (detectedOperator != offer['operator']) {
      showAppMessage(context, AppText.t('offer_operator_mismatch'));
      return;
    }
    if (_otpSent && _onlyDigits(_otp.text).length != 6) {
      showAppMessage(context, AppText.t('invalid_otp'));
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    final result = _otpSent
        ? await _api.confirmDriveOffer(
            email: email,
            driveOfferId: offer['id'].toString(),
            mobileNumber: number,
            operatorName: detectedOperator,
            otp: _onlyDigits(_otp.text),
          )
        : await _api.requestDriveOfferOtp(
            email: email,
            driveOfferId: offer['id'].toString(),
            mobileNumber: number,
            operatorName: detectedOperator,
          );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (!result.ok) {
      showAppMessage(context, result.message);
      return;
    }

    if (!_otpSent) {
      unawaited(MetaAppEventsService.instance.logDriveOfferRequested(
        amount: double.tryParse(offer['total_amount']?.toString() ?? offer['price']?.toString() ?? '') ?? 0,
        operatorName: detectedOperator,
      ));
      setState(() => _otpSent = true);
      showAppMessage(context, AppText.t('otp_sent_message'));
      return;
    }

    await _refreshSessionBalance();
    unawaited(MetaAppEventsService.instance.logDriveOfferCompleted(
      amount: double.tryParse(offer['total_amount']?.toString() ?? offer['price']?.toString() ?? '') ?? 0,
      operatorName: detectedOperator,
    ));
    if (!mounted) return;
    _showSuccess(
      result.data['drive_offer_order'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<void> _refreshSessionBalance() async {
    final email = _session?.userEmail ?? '';
    if (email.trim().isEmpty) return;

    final result = await _api.profile(email: email);
    if (!result.ok) return;

    final user = result.data['user'] as Map<String, dynamic>? ?? {};
    await const SessionStore().saveProfile(
      userName: user['name']?.toString() ?? _session?.userName ?? 'User',
      userEmail: user['email']?.toString() ?? email,
      userPhone: user['phone']?.toString() ?? _session?.userPhone ?? '',
      userAddress: user['address']?.toString() ?? _session?.userAddress ?? '',
      userBalance: double.tryParse(user['balance']?.toString() ?? ''),
    );
  }

  void _showSuccess(Map<String, dynamic> order) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _DriveOfferSuccessSheet(order: order),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: AppText.t('drive_offer_title'),
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.symmetric(horizontal: 14),
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.onBrandMuted,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              splashBorderRadius: BorderRadius.circular(AppRadius.control),
              labelStyle: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              tabs: [
                for (final operator in _operators)
                  Tab(height: 44, text: operator),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: AppLoader())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      for (final operator in _operators)
                        _OfferOperatorView(
                          operatorName: operator,
                          offers: _offers
                              .where((offer) => offer['operator'] == operator)
                              .toList(),
                          selectedOffer: _selectedOffer,
                          phone: _phone,
                          otp: _otp,
                          otpSent: _otpSent,
                          submitting: _submitting,
                          numberOperator: _numberOperator,
                          onSelectOffer: (offer) => setState(() {
                            _selectedOffer = offer;
                            _otpSent = false;
                            _otp.clear();
                          }),
                          onSubmit: _submit,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  String _onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

  String? _detectOperator(String value) {
    final phone = _onlyDigits(value);
    if (phone.length < 3) return null;
    final prefix = phone.substring(0, 3);
    return switch (prefix) {
      '013' || '017' => 'Grameenphone',
      '014' || '019' => 'Banglalink',
      '015' => 'Teletalk',
      '016' => 'Airtel',
      '018' => 'Robi',
      _ => null,
    };
  }
}

class _OfferOperatorView extends StatelessWidget {
  const _OfferOperatorView({
    required this.operatorName,
    required this.offers,
    required this.selectedOffer,
    required this.phone,
    required this.otp,
    required this.otpSent,
    required this.submitting,
    required this.numberOperator,
    required this.onSelectOffer,
    required this.onSubmit,
  });

  final String operatorName;
  final List<Map<String, dynamic>> offers;
  final Map<String, dynamic>? selectedOffer;
  final TextEditingController phone;
  final TextEditingController otp;
  final bool otpSent;
  final bool submitting;
  final String? numberOperator;
  final ValueChanged<Map<String, dynamic>> onSelectOffer;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    final hasSelectedOffer = selectedOffer?['operator'] == operatorName;
    final numberMismatch =
        phone.text.trim().isNotEmpty &&
        numberOperator != null &&
        numberOperator != operatorName;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                operatorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            AppStatusTag(
              label: '${offers.length} ${AppText.t('offers')}',
              color: AppColors.line,
              textColor: AppColors.ink,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (offers.isEmpty)
          const _EmptyOffer()
        else
          AppPanel(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < offers.length; index++) ...[
                  if (index > 0) const Divider(),
                  _OfferCard(
                    offer: offers[index],
                    selected: selectedOffer?['id'] == offers[index]['id'],
                    onTap: () => onSelectOffer(offers[index]),
                  ),
                ],
              ],
            ),
          ),
        if (hasSelectedOffer) ...[
          const SizedBox(height: 12),
          _SelectedOfferForm(
            offer: selectedOffer!,
            phone: phone,
            otp: otp,
            otpSent: otpSent,
            submitting: submitting,
            numberOperator: numberOperator,
            numberMismatch: numberMismatch,
            onSubmit: onSubmit,
          ),
        ],
      ],
    );
  }
}

class _SelectedOfferForm extends StatelessWidget {
  const _SelectedOfferForm({
    required this.offer,
    required this.phone,
    required this.otp,
    required this.otpSent,
    required this.submitting,
    required this.numberOperator,
    required this.numberMismatch,
    required this.onSubmit,
  });

  final Map<String, dynamic> offer;
  final TextEditingController phone;
  final TextEditingController otp;
  final bool otpSent;
  final bool submitting;
  final String? numberOperator;
  final bool numberMismatch;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      borderColor: AppColors.brand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppText.t('number_after_offer'),
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: phone,
            label: AppText.t('mobile_number'),
            hint: AppText.t('mobile_number_hint'),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 10),
          _NumberOperatorStatus(
            offerOperator: offer['operator']?.toString() ?? '',
            numberOperator: numberOperator,
            mismatch: numberMismatch,
          ),
          if (otpSent) ...[
            const SizedBox(height: 16),
            AppTextField(
              controller: otp,
              label: AppText.t('otp_code'),
              hint: AppText.t('otp_hint'),
              keyboardType: TextInputType.number,
            ),
          ],
          const SizedBox(height: 20),
          AppButton(
            label: otpSent
                ? AppText.t('confirm_drive_offer')
                : AppText.t('send_otp'),
            icon: otpSent
                ? Icons.verified_rounded
                : Icons.mark_email_read_rounded,
            loading: submitting,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}

class _NumberOperatorStatus extends StatelessWidget {
  const _NumberOperatorStatus({
    required this.offerOperator,
    required this.numberOperator,
    required this.mismatch,
  });

  final String offerOperator;
  final String? numberOperator;
  final bool mismatch;

  @override
  Widget build(BuildContext context) {
    final ready = numberOperator != null && !mismatch;
    final text = numberOperator == null
        ? AppText.t('operator_waiting')
        : mismatch
        ? AppText.t('offer_operator_mismatch')
        : '$numberOperator ${AppText.t('number_matched')}';

    final color = ready
        ? AppColors.success
        : mismatch
        ? AppColors.warning
        : AppColors.muted;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ready
            ? AppColors.successSoft
            : mismatch
            ? AppColors.warningSoft
            : AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ready ? Icons.check_circle_rounded : Icons.info_outline_rounded,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.selected,
    required this.onTap,
  });

  final Map<String, dynamic> offer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total =
        num.tryParse(offer['total_amount']?.toString() ?? '') ??
        num.tryParse(offer['price']?.toString() ?? '') ??
        0;

    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      offer['title']?.toString() ?? '-',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected ? AppColors.primary : AppColors.hint,
                    size: 21,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      '${offer['data_amount'] ?? '-'} · ${offer['validity'] ?? '-'}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '৳${total.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyOffer extends StatelessWidget {
  const _EmptyOffer();

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: Icons.sim_card_alert_rounded,
      title: AppText.t('no_drive_offers'),
    );
  }
}

class _DriveOfferSuccessSheet extends StatelessWidget {
  const _DriveOfferSuccessSheet({required this.order});

  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const AppPulseIcon(
                    icon: Icons.check_circle_rounded,
                    color: AppColors.successSoft,
                    iconColor: AppColors.success,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppText.t('drive_offer_submitted'),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TicketCard(
                color: AppColors.paper,
                behind: AppColors.surface,
                perforation: AppColors.hint,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                top: _SuccessRow(
                  label: AppText.t('amount'),
                  value: '৳${order['total_amount'] ?? '-'}',
                  large: true,
                ),
                stub: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SuccessRow(
                      label: AppText.t('transaction_id'),
                      value: order['transaction_id']?.toString() ?? '-',
                    ),
                    _SuccessRow(
                      label: AppText.t('operator'),
                      value: order['operator']?.toString() ?? '-',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: AppText.t('done'),
                icon: Icons.done_rounded,
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessRow extends StatelessWidget {
  const _SuccessRow({
    required this.label,
    required this.value,
    this.large = false,
  });

  final String label;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: large ? 28 : 15,
              fontWeight: large ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
