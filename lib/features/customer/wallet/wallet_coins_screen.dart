import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/payment_review_repository.dart';
import 'package:kurly_saloon/data/repositories/wallet_offers_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/payment_review_models.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';

class WalletCoinsScreen extends ConsumerStatefulWidget {
  const WalletCoinsScreen({super.key});

  @override
  ConsumerState<WalletCoinsScreen> createState() => _WalletCoinsScreenState();
}

class _WalletCoinsScreenState extends ConsumerState<WalletCoinsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  bool _loading = true;
  Object? _error;
  WalletSummaryModel? _summary;
  CoinBalanceModel? _coinBalance;
  List<WalletTransactionModel> _walletTxns = const [];
  List<WalletTransactionModel> _coinTxns = const [];
  List<PaymentModel> _payments = const [];
  bool _addingMoney = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final walletRepo = ref.read(walletOffersRepositoryProvider);
      final payRepo = ref.read(paymentReviewRepositoryProvider);

      final summaryFuture = walletRepo.getWalletSummary();
      final coinBalanceFuture = walletRepo.getCoinBalance();
      final walletTxnFuture = walletRepo.getWalletTransactions();
      final coinTxnFuture = walletRepo.getCoinTransactions();
      final paymentsFuture = payRepo.getMyPayments().catchError((_) => <PaymentModel>[]);

      final summary = await summaryFuture;
      final coinBalance = await coinBalanceFuture;
      final walletTxns = await walletTxnFuture;
      final coinTxns = await coinTxnFuture;
      final payments = await paymentsFuture;

      if (!mounted) return;
      setState(() {
        _summary = summary;
        _coinBalance = coinBalance;
        _walletTxns = walletTxns;
        _coinTxns = coinTxns;
        _payments = payments;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _openAddMoneyDialog() async {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final submitted = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Money to Wallet'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter amount to top up via backend wallet gateway.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) =>
                    Validators.positiveNumber(v, 'Top-up amount'),
                decoration: const InputDecoration(
                  label: AppFormLabel('Amount (INR)', requiredField: true),
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [200, 500, 1000]
                    .map(
                      (preset) => ActionChip(
                        label: Text('+$preset'),
                        onPressed: () => amountCtrl.text = '$preset',
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(double.parse(amountCtrl.text.trim()));
            },
            child: const Text('Proceed'),
          ),
        ],
      ),
    );
    amountCtrl.dispose();
    if (submitted == null) return;

    setState(() => _addingMoney = true);
    try {
      final walletRepo = ref.read(walletOffersRepositoryProvider);
      final init = await walletRepo.initiateWalletTopup(
        amount: submitted,
        idempotencyKey: 'topup-${DateTime.now().millisecondsSinceEpoch}',
      );
      if (!mounted) return;
      setState(() => _addingMoney = false);
      await _showTopupVerificationDialog(init);
      await _load();
    } catch (e) {
      if (!mounted) return;
      if (e is ApiException && e.isNotFound) {
        AppSnackbar.showError(
          context,
          'Wallet top-up endpoint (/api/wallet/topup/initiate) returned 404 on this backend.',
        );
      } else {
        AppSnackbar.showError(context, e);
      }
      if (mounted) setState(() => _addingMoney = false);
    }
  }

  Future<void> _showTopupVerificationDialog(WalletTopupInitModel init) async {
    final formKey = GlobalKey<FormState>();
    final orderCtrl = TextEditingController(text: init.gatewayOrderId ?? '');
    final payCtrl = TextEditingController();
    final sigCtrl = TextEditingController();
    var verifying = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Complete Wallet Top-Up'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    init.message ??
                        'Gateway order created for ${CurrencyUtils.formatInr(init.amount)}. Verify the gateway payment reference below to credit your wallet.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: orderCtrl,
                    validator: (v) =>
                        Validators.requiredText(v, 'Gateway Order ID', min: 3),
                    decoration: const InputDecoration(
                      label: AppFormLabel('Gateway Order ID', requiredField: true),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: payCtrl,
                    validator: (v) =>
                        Validators.requiredText(v, 'Gateway Payment ID', min: 3),
                    decoration: const InputDecoration(
                      label: AppFormLabel('Gateway Payment ID', requiredField: true),
                      hintText: 'pay_...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: sigCtrl,
                    validator: (v) =>
                        Validators.requiredText(v, 'Signature', min: 3),
                    decoration: const InputDecoration(
                      label: AppFormLabel('Gateway Signature', requiredField: true),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: verifying ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: verifying
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => verifying = true);
                      try {
                        final updated = await ref
                            .read(walletOffersRepositoryProvider)
                            .verifyWalletTopup(
                              gatewayOrderId: orderCtrl.text.trim(),
                              gatewayPaymentId: payCtrl.text.trim(),
                              signature: sigCtrl.text.trim(),
                            );
                        if (!mounted) return;
                        setState(() => _summary = updated);
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          AppSnackbar.showSuccess(
                            context,
                            'Wallet topped up! Balance: ${CurrencyUtils.formatInr(updated.balance)}',
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => verifying = false);
                          AppSnackbar.showError(ctx, e);
                        }
                      }
                    },
              child: Text(verifying ? 'Verifying...' : 'Verify Top-Up'),
            ),
          ],
        ),
      ),
    );
    orderCtrl.dispose();
    payCtrl.dispose();
    sigCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final refunds = _payments
        .where((p) => p.status == PaymentStatus.refunded)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallet & KurlySaloon Coins'),
        actions: [
          IconButton(
            tooltip: 'Refresh wallet',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Wallet'),
            Tab(text: 'Coins'),
            Tab(text: 'Payments'),
          ],
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoadingView(message: 'Loading wallet & payments...')
            : _error != null
                ? ErrorStateView(error: _error!, onRetry: _load)
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildWalletTab(context),
                      _buildCoinsTab(context),
                      _buildPaymentsTab(context, refunds),
                    ],
                  ),
      ),
    );
  }

  Widget _buildWalletTab(BuildContext context) {
    return ResponsiveContainer(
      maxWidth: 780,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: AppColors.brandHeroGradient,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: AppColors.secondaryLight,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Available Wallet Balance',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                        ),
                      ),
                      StatusPill(
                        label: _summary != null ? 'Synced' : 'Server Pending',
                        color: Colors.white,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _summary != null
                        ? CurrencyUtils.formatInr(_summary!.balance)
                        : 'Unavailable',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _summary != null
                        ? '${_coinBalance?.coinBalance ?? _summary!.coinBalance} KurlySaloon Coins available'
                        : 'Connected backend returned 404 for GET /api/wallet. Tap Initialize Wallet or view Payments tab.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (_summary == null) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                            onPressed: _addingMoney
                                ? null
                                : () async {
                                    setState(() => _addingMoney = true);
                                    try {
                                      final w = await ref
                                          .read(walletOffersRepositoryProvider)
                                          .createWallet();
                                      if (!mounted) return;
                                      setState(() => _summary = w);
                                      if (context.mounted) {
                                        AppSnackbar.showSuccess(
                                          context,
                                          'Wallet activated!',
                                        );
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        AppSnackbar.showError(context, e);
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _addingMoney = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.bolt_rounded, size: 18),
                            label: const Text('Create Wallet'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.secondaryLight,
                            foregroundColor: AppColors.primaryDark,
                          ),
                          onPressed: _addingMoney ? null : _openAddMoneyDialog,
                          icon: const Icon(Icons.add_card_rounded, size: 18),
                          label: Text(_addingMoney ? 'Processing...' : 'Add Money'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const AppSectionHeader(
              title: 'Wallet Transaction History',
              subtitle: 'Top-ups, debits & server-verified wallet refunds',
            ),
            const SizedBox(height: 8),
            if (_walletTxns.isEmpty)
              const AppSurfaceCard(
                child: Text(
                  'No wallet transactions recorded yet.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final txn in _walletTxns) ...[
                _TxnRowCard(txn: txn, isCoin: false),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildCoinsTab(BuildContext context) {
    final s = _summary;
    final c = _coinBalance;
    final availableCoins = c?.coinBalance ?? s?.coinBalance;
    final earnedCoins = c?.earnedCoins ?? s?.earnedCoins;
    final redeemedCoins = c?.redeemedCoins ?? s?.redeemedCoins;
    final rate = c?.coinRedemptionRate ?? s?.coinRedemptionRate;
    final maxPct = c?.maxRedeemablePercent ?? s?.maxRedeemablePercent;
    final earningRule = c?.coinEarningRule ?? s?.coinEarningRule;
    final expNote = c?.coinExpirationNote ?? s?.coinExpirationNote;

    return ResponsiveContainer(
      maxWidth: 780,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          children: [
            AppFormSection(
              title: 'KurlySaloon Coins Overview',
              subtitle:
                  'Redemption rate and max discount limits are fetched dynamically from backend configuration.',
              icon: Icons.stars_rounded,
              children: [
                AppKeyValueRow(
                  label: 'Available Coins',
                  value: availableCoins != null
                      ? '$availableCoins'
                      : 'Pending backend API',
                  bold: true,
                  valueColor: AppColors.primary,
                ),
                AppKeyValueRow(
                  label: 'Total Earned Coins',
                  value: earnedCoins != null ? '$earnedCoins' : '--',
                ),
                AppKeyValueRow(
                  label: 'Total Redeemed Coins',
                  value: redeemedCoins != null ? '$redeemedCoins' : '--',
                ),
                if (rate != null)
                  AppKeyValueRow(
                    label: 'Backend Coin Rate',
                    value: '1 coin = ₹${rate.toStringAsFixed(2)}',
                  ),
                if (maxPct != null)
                  AppKeyValueRow(
                    label: 'Max Redemption Limit',
                    value: '${maxPct.toStringAsFixed(0)}% per booking',
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppFormSection(
              title: 'Earning Rules & Expiration',
              icon: Icons.rule_rounded,
              children: [
                Text(
                  earningRule ??
                      'Coin earning rules and expiration dates are governed by backend wallet policy (/api/coins/balance).',
                ),
                if (expNote != null) ...[
                  const SizedBox(height: 8),
                  StatusPill(
                    label: expNote,
                    color: AppColors.warning,
                    icon: Icons.schedule_rounded,
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const AppSectionHeader(title: 'Coin Activity'),
            const SizedBox(height: 8),
            if (_coinTxns.isEmpty)
              const AppSurfaceCard(
                child: Text(
                  'No coin transactions recorded yet.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final txn in _coinTxns) ...[
                _TxnRowCard(txn: txn, isCoin: true),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentsTab(BuildContext context, List<PaymentModel> refunds) {
    return ResponsiveContainer(
      maxWidth: 780,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          children: [
            AppFormSection(
              title: 'Refund Summary',
              subtitle: 'Live refund status synced from /api/payments/my',
              icon: Icons.replay_circle_filled_outlined,
              children: [
                AppKeyValueRow(
                  label: 'Total Transactions',
                  value: '${_payments.length}',
                ),
                AppKeyValueRow(
                  label: 'Refunded Payments',
                  value: '${refunds.length}',
                  valueColor: AppColors.info,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const AppSectionHeader(
              title: 'Payment & Refund History',
              subtitle: 'All booking receipts synced from backend',
            ),
            const SizedBox(height: 8),
            if (_payments.isEmpty)
              EmptyStateView(
                icon: Icons.receipt_long_outlined,
                title: 'No payment records',
                subtitle: 'Your paid bookings and refunds will appear here.',
                actionLabel: 'Refresh',
                onAction: _load,
              )
            else
              for (final p in _payments) ...[
                AppSurfaceCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.bookingReference ?? 'Booking ${p.bookingId}',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${p.paymentMethod.label} • ${DateTimeUtils.displayDateTime(p.paidAt ?? p.createdAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (p.transactionReference != null)
                              Text(
                                'Ref: ${p.transactionReference}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyUtils.formatInr(p.amount),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          StatusPill(
                            label: p.status.label,
                            color: paymentStatusColor(p.status),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _TxnRowCard extends StatelessWidget {
  const _TxnRowCard({required this.txn, required this.isCoin});

  final WalletTransactionModel txn;
  final bool isCoin;

  @override
  Widget build(BuildContext context) {
    final isCredit = txn.type.toUpperCase().contains('CREDIT') ||
        txn.type.toUpperCase().contains('REFUND') ||
        txn.type.toUpperCase().contains('EARN');
    final color = isCredit ? AppColors.success : AppColors.error;
    final prefix = isCredit ? '+' : '-';
    final amountText = isCoin
        ? '$prefix${txn.coins} coins'
        : '$prefix${CurrencyUtils.formatInr(txn.amount)}';

    return AppSurfaceCard(
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.description,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (txn.createdAt != null)
                  Text(
                    DateTimeUtils.displayDateTime(txn.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Text(
            amountText,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
