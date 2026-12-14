import 'package:flutter/material.dart';
import 'package:flutter_apps/src/shared/widgets/app_motion.dart';
import 'package:flutter_apps/src/core/app_colors.dart';
import 'package:flutter_apps/src/core/app_theme.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/session_store.dart';
import 'package:flutter_apps/src/shared/utils/snackbars.dart';
import 'package:flutter_apps/src/shared/widgets/app_surfaces.dart';

class BeneficiariesPage extends StatefulWidget {
  const BeneficiariesPage({super.key});

  @override
  State<BeneficiariesPage> createState() => _BeneficiariesPageState();
}

class _BeneficiariesPageState extends State<BeneficiariesPage> {
  final _api = AuthApi();
  String _email = '';
  String _type = 'recharge';
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final session = await const SessionStore().load();
    _email = session.userEmail;
    await _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await _api.beneficiaries(email: _email, type: _type);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _items = result.data['beneficiaries'] as List<dynamic>? ?? [];
    });
  }

  Future<void> _openForm([Map<String, dynamic>? item]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BeneficiarySheet(email: _email, type: _type, item: item),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final result = await _api.deleteBeneficiary(
      id: item['id'].toString(),
      email: _email,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(safeAppMessageText(result.message))));
    if (result.ok) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Column(
        children: [
          AppPageHeader(
            title: 'Beneficiaries',
            trailing: AppHeaderButton(
              icon: Icons.add_rounded,
              onTap: () => _openForm(),
            ),
            bottom: Row(
              children: [
                _TypeTab(
                  label: 'Recharge',
                  value: 'recharge',
                  selected: _type,
                  onTap: _selectType,
                ),
                const SizedBox(width: 8),
                _TypeTab(
                  label: 'Bill',
                  value: 'bill',
                  selected: _type,
                  onTap: _selectType,
                ),
                const SizedBox(width: 8),
                _TypeTab(
                  label: 'Bank',
                  value: 'bank',
                  selected: _type,
                  onTap: _selectType,
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: AppLoader())
                : _items.isEmpty
                ? const SingleChildScrollView(
                    padding: EdgeInsets.all(16),
                    child: AppEmptyState(
                      icon: Icons.person_add_alt_1_rounded,
                      title: 'No saved beneficiary yet.',
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      AppPanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < _items.length; i++) ...[
                              if (i > 0) const Divider(),
                              _BeneficiaryRow(
                                item: _items[i] as Map<String, dynamic>,
                                onEdit: () => _openForm(
                                  _items[i] as Map<String, dynamic>,
                                ),
                                onDelete: () =>
                                    _delete(_items[i] as Map<String, dynamic>),
                              ),
                            ],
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

  void _selectType(String value) {
    if (_type == value) return;
    setState(() => _type = value);
    _load();
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String value;
  final String selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final active = selected == value;
    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          color: active ? Colors.white : AppColors.brandRaised,
          borderRadius: BorderRadius.circular(AppRadius.control),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onTap(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active ? AppColors.brand : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BeneficiaryRow extends StatelessWidget {
  const _BeneficiaryRow({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      item['provider'],
      item['mobile_number'],
      item['account_number'],
    ].where((value) => (value ?? '').toString().isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        children: [
          const AppIconBox(icon: Icons.bookmark_added_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['label']?.toString() ?? 'Saved receiver',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle.isEmpty ? 'Ready for quick payment' : subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class _BeneficiarySheet extends StatefulWidget {
  const _BeneficiarySheet({required this.email, required this.type, this.item});

  final String email;
  final String type;
  final Map<String, dynamic>? item;

  @override
  State<_BeneficiarySheet> createState() => _BeneficiarySheetState();
}

class _BeneficiarySheetState extends State<_BeneficiarySheet> {
  final _api = AuthApi();
  late final TextEditingController _label;
  late final TextEditingController _provider;
  late final TextEditingController _accountName;
  late final TextEditingController _accountNumber;
  late final TextEditingController _mobileNumber;
  bool _favorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item ?? {};
    _label = TextEditingController(text: item['label']?.toString() ?? '');
    _provider = TextEditingController(text: item['provider']?.toString() ?? '');
    _accountName = TextEditingController(
      text: item['account_name']?.toString() ?? '',
    );
    _accountNumber = TextEditingController(
      text: item['account_number']?.toString() ?? '',
    );
    _mobileNumber = TextEditingController(
      text: item['mobile_number']?.toString() ?? '',
    );
    _favorite = item['is_favorite'] == true;
  }

  @override
  void dispose() {
    _label.dispose();
    _provider.dispose();
    _accountName.dispose();
    _accountNumber.dispose();
    _mobileNumber.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await _api.saveBeneficiary(
      id: widget.item?['id']?.toString(),
      email: widget.email,
      type: widget.type,
      label: _label.text.trim(),
      provider: _provider.text.trim(),
      accountName: _accountName.text.trim(),
      accountNumber: _accountNumber.text.trim(),
      mobileNumber: _mobileNumber.text.trim(),
      isFavorite: _favorite,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(safeAppMessageText(result.message))));
    if (result.ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.sheet),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.item == null ? 'Save New Receiver' : 'Edit Receiver',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _Input(controller: _label, label: 'Label'),
                _Input(controller: _provider, label: 'Provider / Bank'),
                _Input(controller: _accountName, label: 'Account Name'),
                _Input(controller: _accountNumber, label: 'Account Number'),
                _Input(controller: _mobileNumber, label: 'Mobile Number'),
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _favorite,
                    onChanged: (value) => setState(() => _favorite = value),
                    title: const Text(
                      'Mark as favorite',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 56,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving...' : 'Save Beneficiary'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
