import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/admin_repository.dart';
import 'package:kurly_saloon/domain/models/admin_operations_models.dart';
import 'package:kurly_saloon/domain/models/admin_user_models.dart';
import 'package:kurly_saloon/features/admin/admin_shell.dart';

class AdminFinanceScreen extends ConsumerStatefulWidget {
  const AdminFinanceScreen({super.key, this.initialCustomerId});

  final String? initialCustomerId;

  @override
  ConsumerState<AdminFinanceScreen> createState() => _AdminFinanceScreenState();
}

class _AdminFinanceScreenState extends ConsumerState<AdminFinanceScreen> {
  final _walletFormKey = GlobalKey<FormState>();
  final _coinsFormKey = GlobalKey<FormState>();
  final _refundFormKey = GlobalKey<FormState>();

  late final TextEditingController _walletCustCtrl;
  final _walletAmtCtrl = TextEditingController(text: '500');
  final _walletReasonCtrl = TextEditingController();
  bool _walletCredit = true;
  bool _submittingWallet = false;
  AdminWalletAdjustResultModel? _walletResult;

  late final TextEditingController _coinsCustCtrl;
  final _coinsAmtCtrl = TextEditingController(text: '100');
  final _coinsReasonCtrl = TextEditingController();
  bool _coinsCredit = true;
  bool _coinsPromo = true;
  bool _submittingCoins = false;
  bool _expiringCoins = false;
  AdminCoinsAdjustResultModel? _coinsResult;
  AdminCoinsExpireResultModel? _expireResult;

  final _refundBookingCtrl = TextEditingController();
  final _refundReasonCtrl = TextEditingController();
  bool _submittingRefund = false;
  AdminDisputeRefundResultModel? _refundResult;

  List<AdminUserModel> _users = const [];

  @override
  void initState() {
    super.initState();
    _walletCustCtrl = TextEditingController(text: widget.initialCustomerId ?? '');
    _coinsCustCtrl = TextEditingController(text: widget.initialCustomerId ?? '');
    Future.microtask(_loadUsers);
  }

  @override
  void didUpdateWidget(covariant AdminFinanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCustomerId != null &&
        widget.initialCustomerId!.isNotEmpty &&
        widget.initialCustomerId != oldWidget.initialCustomerId) {
      _walletCustCtrl.text = widget.initialCustomerId!;
      _coinsCustCtrl.text = widget.initialCustomerId!;
    }
  }

  @override
  void dispose() {
    _walletCustCtrl.dispose();
    _walletAmtCtrl.dispose();
    _walletReasonCtrl.dispose();
    _coinsCustCtrl.dispose();
    _coinsAmtCtrl.dispose();
    _coinsReasonCtrl.dispose();
    _refundBookingCtrl.dispose();
    _refundReasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      final paged = await ref.read(adminRepositoryProvider).getUsersPaged(size: 100);
      if (!mounted) return;
      setState(() => _users = paged.content);
    } catch (_) {
      // Manual ID entry always remains available even if user list fetch fails
    }
  }

  Future<void> _pickCustomer(TextEditingController targetCtrl) async {
    if (_users.isEmpty) {
      await _loadUsers();
    }
    if (!mounted) return;
    final picked = await showDialog<AdminUserModel>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Customer / User'),
        content: SizedBox(
          width: 440,
          child: _users.isEmpty
              ? const Text(
                  'No users fetched yet. Enter the Customer User ID directly or refresh Users tab.',
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _users.length,
                    separatorBuilder: (_, _) => const Divider(height: 8),
                    itemBuilder: (_, i) {
                      final u = _users[i];
                      return ListTile(
                        dense: true,
                        title: Text('${u.name} (${u.role.label})'),
                        subtitle: Text('${u.email} • ID: ${u.id}'),
                        onTap: () => Navigator.of(ctx).pop(u),
                      );
                    },
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (picked != null) {
      targetCtrl.text = picked.id;
    }
  }

  Future<void> _submitWallet() async {
    if (!_walletFormKey.currentState!.validate()) return;
    setState(() => _submittingWallet = true);
    try {
      final res = await ref.read(adminRepositoryProvider).adjustCustomerWallet(
            customerId: _walletCustCtrl.text.trim(),
            credit: _walletCredit,
            amount: double.parse(_walletAmtCtrl.text.trim()),
            reason: _walletReasonCtrl.text,
          );
      if (!mounted) return;
      setState(() => _walletResult = res);
      AppSnackbar.showSuccess(
        context,
        res.message ??
            'Wallet ${_walletCredit ? 'credited' : 'debited'} successfully!',
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _submittingWallet = false);
    }
  }

  Future<void> _submitCoins() async {
    if (!_coinsFormKey.currentState!.validate()) return;
    setState(() => _submittingCoins = true);
    try {
      final res = await ref.read(adminRepositoryProvider).adjustCustomerCoins(
            customerId: _coinsCustCtrl.text.trim(),
            credit: _coinsCredit,
            coins: int.parse(_coinsAmtCtrl.text.trim()),
            promotional: _coinsPromo,
            reason: _coinsReasonCtrl.text,
          );
      if (!mounted) return;
      setState(() => _coinsResult = res);
      AppSnackbar.showSuccess(
        context,
        res.message ??
            'Coins ${_coinsCredit ? 'granted' : 'adjusted'} successfully!',
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _submittingCoins = false);
    }
  }

  Future<void> _runExpireSweep() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Trigger Coin Expiry Sweep?'),
        content: const Text(
          'Runs POST /api/coins/admin/expire to expire all due customer KurlySaloon Coins immediately.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Run Sweep'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _expiringCoins = true);
    try {
      final res = await ref.read(adminRepositoryProvider).expireDueCoins();
      if (!mounted) return;
      setState(() => _expireResult = res);
      AppSnackbar.showSuccess(
        context,
        res.message ?? 'Due coin expiry sweep completed!',
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _expiringCoins = false);
    }
  }

  Future<void> _submitDisputeRefund() async {
    if (!_refundFormKey.currentState!.validate()) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Admin Refund Override?'),
        content: Text(
          'Issue coordinated admin override refund for booking "${_refundBookingCtrl.text.trim()}"?',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Process Refund'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _submittingRefund = true);
    try {
      final res = await ref.read(adminRepositoryProvider).refundBookingAdmin(
            bookingId: _refundBookingCtrl.text.trim(),
            reason: _refundReasonCtrl.text,
          );
      if (!mounted) return;
      setState(() => _refundResult = res);
      AppSnackbar.showSuccess(
        context,
        res.message ?? 'Admin dispute refund processed!',
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _submittingRefund = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resp = Responsive.of(context);
    final cols = resp.gridColumns(minCardWidth: 380, maxColumns: 2);

    final sections = [
      _buildWalletSection(),
      _buildCoinsSection(),
      _buildRefundSection(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallet, Coins & Refunds'),
        actions: buildAdminAppBarActions(context),
      ),
      body: ResponsiveContainer(
        maxWidth: 1360,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          children: [
            if (cols == 1)
              for (int i = 0; i < sections.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                sections[i],
              ]
            else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: sections[0]),
                  const SizedBox(width: 14),
                  Expanded(child: sections[1]),
                ],
              ),
              const SizedBox(height: 14),
              sections[2],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWalletSection() {
    return Form(
      key: _walletFormKey,
      child: AppFormSection(
        title: 'Customer Wallet Adjust (Sec 14)',
        subtitle: 'Credit or debit verified customer wallet balance',
        icon: Icons.account_balance_wallet_outlined,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _walletCustCtrl,
                  validator: (v) =>
                      Validators.requiredText(v, 'Customer ID', min: 2),
                  decoration: const InputDecoration(
                    label: AppFormLabel('Customer User ID', requiredField: true),
                    hintText: 'Paste ID or pick user',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _pickCustomer(_walletCustCtrl),
                icon: const Icon(Icons.person_search_rounded, size: 18),
                label: const Text('Pick'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Credit (+)')),
              ButtonSegment(value: false, label: Text('Debit (-)')),
            ],
            selected: {_walletCredit},
            onSelectionChanged: (s) => setState(() => _walletCredit = s.first),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _walletAmtCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) => Validators.positiveNumber(v, 'Amount'),
            decoration: const InputDecoration(
              label: AppFormLabel('Amount (INR)', requiredField: true),
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _walletReasonCtrl,
            validator: (v) => Validators.requiredText(v, 'Reason', min: 3),
            decoration: const InputDecoration(
              label: AppFormLabel('Adjustment Reason', requiredField: true),
              hintText: 'e.g. Promotional welcome credit',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _submittingWallet ? null : _submitWallet,
              icon: const Icon(Icons.bolt_rounded, size: 18),
              label: Text(
                _submittingWallet ? 'Applying...' : 'Apply Wallet Adjustment',
              ),
            ),
          ),
          if (_walletResult != null) ...[
            const SizedBox(height: 10),
            StatusPill(
              label: _walletResult!.balance != null
                  ? 'Updated Balance: ${CurrencyUtils.formatInr(_walletResult!.balance!)}'
                  : (_walletResult!.message ?? 'Adjustment recorded'),
              color: AppColors.success,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCoinsSection() {
    return Form(
      key: _coinsFormKey,
      child: AppFormSection(
        title: 'KurlySaloon Coins Admin (Sec 15)',
        subtitle: 'Issue promotional coins or run due coin expiry sweep',
        icon: Icons.stars_rounded,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _coinsCustCtrl,
                  validator: (v) =>
                      Validators.requiredText(v, 'Customer ID', min: 2),
                  decoration: const InputDecoration(
                    label: AppFormLabel('Customer User ID', requiredField: true),
                    hintText: 'Paste ID or pick user',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _pickCustomer(_coinsCustCtrl),
                icon: const Icon(Icons.person_search_rounded, size: 18),
                label: const Text('Pick'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Grant Coins (+)')),
              ButtonSegment(value: false, label: Text('Deduct Coins (-)')),
            ],
            selected: {_coinsCredit},
            onSelectionChanged: (s) => setState(() => _coinsCredit = s.first),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _coinsAmtCtrl,
            keyboardType: TextInputType.number,
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              if (n == null || n <= 0) return 'Enter a positive integer count';
              return null;
            },
            decoration: const InputDecoration(
              label: AppFormLabel('Coins Count', requiredField: true),
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Promotional Bonus Grant'),
            value: _coinsPromo,
            onChanged: (v) => setState(() => _coinsPromo = v),
          ),
          TextFormField(
            controller: _coinsReasonCtrl,
            validator: (v) => Validators.requiredText(v, 'Reason', min: 3),
            decoration: const InputDecoration(
              label: AppFormLabel('Reason', requiredField: true),
              hintText: 'e.g. Launch reward bonus',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _submittingCoins ? null : _submitCoins,
                icon: const Icon(Icons.stars_rounded, size: 18),
                label: Text(_submittingCoins ? 'Saving...' : 'Apply Coins'),
              ),
              OutlinedButton.icon(
                onPressed: _expiringCoins ? null : _runExpireSweep,
                icon: const Icon(Icons.cleaning_services_rounded, size: 17),
                label: Text(
                  _expiringCoins ? 'Sweeping...' : 'Expire Due Coins',
                ),
              ),
            ],
          ),
          if (_coinsResult != null) ...[
            const SizedBox(height: 10),
            StatusPill(
              label: _coinsResult!.coinBalance != null
                  ? 'New Coin Balance: ${_coinsResult!.coinBalance}'
                  : (_coinsResult!.message ?? 'Coin ledger updated'),
              color: AppColors.success,
            ),
          ],
          if (_expireResult != null) ...[
            const SizedBox(height: 8),
            StatusPill(
              label: _expireResult!.message ??
                  'Expired ${_expireResult!.expiredCoins} coins (${_expireResult!.expiredAccounts} accounts)',
              color: AppColors.info,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRefundSection() {
    return Form(
      key: _refundFormKey,
      child: AppFormSection(
        title: 'Admin Dispute Refund Override (Sec 19)',
        subtitle: 'Coordinated wallet + coin + payment reversal for disputed bookings',
        icon: Icons.gavel_rounded,
        children: [
          TextFormField(
            controller: _refundBookingCtrl,
            validator: (v) => Validators.requiredText(v, 'Booking ID', min: 2),
            decoration: const InputDecoration(
              label: AppFormLabel('Booking ID', requiredField: true),
              hintText: 'Enter exact bookingId to refund',
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _refundReasonCtrl,
            maxLines: 2,
            validator: (v) => Validators.requiredText(v, 'Reason', min: 4),
            decoration: const InputDecoration(
              label: AppFormLabel('Dispute Settlement Reason', requiredField: true),
              hintText: 'e.g. Admin dispute settlement',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: _submittingRefund ? null : _submitDisputeRefund,
            icon: const Icon(Icons.reply_all_rounded, size: 18),
            label: Text(
              _submittingRefund
                  ? 'Processing Refund...'
                  : 'Issue Admin Dispute Refund',
            ),
          ),
          if (_refundResult != null) ...[
            const SizedBox(height: 10),
            StatusPill(
              label: _refundResult!.refundedAmount != null
                  ? 'Refunded ${CurrencyUtils.formatInr(_refundResult!.refundedAmount!)} (${_refundResult!.status ?? 'COMPLETED'})'
                  : (_refundResult!.message ?? 'Dispute refund processed'),
              color: AppColors.success,
            ),
          ],
        ],
      ),
    );
  }
}
