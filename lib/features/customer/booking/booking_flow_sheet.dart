import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/salon_avatar_image.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/booking_repository.dart';
import 'package:kurly_saloon/data/repositories/payment_review_repository.dart';
import 'package:kurly_saloon/data/repositories/public_repository.dart';
import 'package:kurly_saloon/data/repositories/wallet_offers_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/payment_review_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/service_models.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';
import 'package:qr_flutter/qr_flutter.dart';

class BookingFlowSheet extends ConsumerStatefulWidget {
  const BookingFlowSheet({
    super.key,
    required this.salon,
    required this.branch,
    required this.services,
    this.initialService,
    this.initialBarber,
  });

  final SalonModel salon;
  final BranchModel branch;
  final List<PublicBranchServiceModel> services;
  final PublicBranchServiceModel? initialService;
  final BarberModel? initialBarber;

  @override
  ConsumerState<BookingFlowSheet> createState() => _BookingFlowSheetState();
}

class _BookingFlowSheetState extends ConsumerState<BookingFlowSheet> {
  int _step = 0;
  bool _reverse = false;

  PublicBranchServiceModel? _selectedService;
  BarberModel? _selectedBarber;
  List<BarberModel> _capableBarbers = [];
  bool _loadingBarbers = false;

  BookingType _bookingType = BookingType.preBooking;
  DateTime _selectedDate = DateTime.now();
  List<TimeSlotModel> _slots = [];
  bool _loadingSlots = false;
  TimeSlotModel? _selectedSlot;

  PaymentMethod _paymentMethod = PaymentMethod.payAtSalon;
  final _notesCtrl = TextEditingController();
  final _utrCtrl = TextEditingController();
  final _couponCtrl = TextEditingController();
  bool _useWallet = false;
  bool _useCoins = false;
  bool _quoting = false;
  CheckoutQuoteModel? _quote;
  String? _quoteNotice;
  int _availableCoins = 0;

  bool _submitting = false;
  BookingModel? _createdBooking;
  PaymentModel? _createdPayment;

  @override
  void initState() {
    super.initState();
    _selectedService = widget.initialService ??
        (widget.services.isNotEmpty ? widget.services.first : null);
    _selectedBarber = widget.initialBarber;
    if (_selectedService != null) {
      _loadCapableBarbers(_selectedService!.offeringId);
      if (widget.initialService != null) {
        _step = 1;
      }
    }
    _loadCustomerBalances();
  }

  Future<void> _loadCustomerBalances() async {
    try {
      final coins = await ref.read(walletOffersRepositoryProvider).getCoinBalance();
      if (!mounted || coins == null) return;
      setState(() => _availableCoins = coins.coinBalance);
    } catch (_) {
      // Wallet / Coins optional if user is guest or backend not initialized yet
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _utrCtrl.dispose();
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchCheckoutQuote() async {
    if (_selectedService == null) return;
    final code = _couponCtrl.text.trim().toUpperCase();
    setState(() {
      _quoting = true;
      _quoteNotice = null;
    });
    try {
      final walletRepo = ref.read(walletOffersRepositoryProvider);
      CheckoutQuoteModel? couponQuote;
      if (code.isNotEmpty) {
        couponQuote = await walletRepo.calculateCoupon(
          couponCode: code,
          salonId: widget.salon.id,
          branchId: widget.branch.id,
          bookingAmount: _selectedService!.price,
        );
      }
      final summary = _useWallet
          ? await walletRepo.getWalletSummary(autoCreate: false)
          : null;
      final coinsInfo =
          _useCoins ? await walletRepo.getCoinBalance() : null;

      if (!mounted) return;
      final base = couponQuote?.serviceAmount ?? _selectedService!.price;
      final offerDisc = couponQuote?.discountAmount ?? 0.0;
      final afterOffer = (base - offerDisc).clamp(0.0, base);

      var coinsRedeemed = 0;
      var coinsDiscount = 0.0;
      if (_useCoins &&
          coinsInfo != null &&
          coinsInfo.coinBalance > 0 &&
          coinsInfo.coinRedemptionRate != null) {
        final rate = coinsInfo.coinRedemptionRate!;
        final maxPct = (coinsInfo.maxRedeemablePercent ?? 100) / 100.0;
        final capDiscount = afterOffer * maxPct;
        final maxCoinsByCap =
            rate > 0 ? (capDiscount / rate).floor() : 0;
        coinsRedeemed = coinsInfo.coinBalance < maxCoinsByCap
            ? coinsInfo.coinBalance
            : maxCoinsByCap;
        coinsDiscount = (coinsRedeemed * rate).clamp(0.0, afterOffer);
      }

      final afterCoins = (afterOffer - coinsDiscount).clamp(0.0, afterOffer);
      final walletUsed = (_useWallet && summary != null)
          ? (summary.balance < afterCoins ? summary.balance : afterCoins)
          : 0.0;
      final remaining = (afterCoins - walletUsed).clamp(0.0, afterCoins);

      setState(() {
        _availableCoins = coinsInfo?.coinBalance ?? _availableCoins;
        _quote = CheckoutQuoteModel(
          serviceAmount: base,
          discountAmount: offerDisc,
          appliedOfferCode: couponQuote?.appliedOfferCode ?? (code.isNotEmpty ? code : null),
          coinsRedeemed: coinsRedeemed,
          coinsDiscountAmount: coinsDiscount,
          walletAmountUsed: walletUsed,
          remainingPayable: remaining,
          valid: couponQuote?.valid ?? true,
          message: couponQuote?.message,
        );
        _quoteNotice = couponQuote != null && !couponQuote.valid
            ? (couponQuote.message ?? 'Coupon code is not valid for this booking.')
            : (_useWallet || _useCoins)
                ? 'Final wallet & coin deduction is confirmed by backend checkout on booking.'
                : null;
        _quoting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _quoting = false;
        _quote = null;
        _quoteNotice = e.isNotFound
            ? 'Coupon quote endpoint (/api/offers/calculate) returned 404; standard service total applies.'
            : e.displayMessage;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _quoting = false;
        _quoteNotice = 'Unable to calculate quote right now.';
      });
    }
  }

  bool get _isTodaySelected =>
      DateTimeUtils.isSameCalendarDay(_selectedDate, DateTime.now());

  bool get _walkInAllowed => widget.branch.isOpen && _isTodaySelected;

  Future<void> _loadCapableBarbers(String offeringId) async {
    setState(() => _loadingBarbers = true);
    try {
      final list = await ref
          .read(publicRepositoryProvider)
          .getBranchBarbers(widget.branch.id, offeringId: offeringId);
      if (!mounted) return;
      BarberModel? matched = _selectedBarber;
      if (matched != null &&
          !list.any((b) => b.barberProfileId == matched!.barberProfileId)) {
        matched = null;
      }
      setState(() {
        _capableBarbers = list;
        _selectedBarber = matched ?? (list.isNotEmpty ? list.first : null);
        _loadingBarbers = false;
      });
      if (_selectedBarber != null) {
        await _loadSlots();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingBarbers = false);
        AppSnackbar.showError(context, e);
      }
    }
  }

  Future<void> _loadSlots() async {
    if (_selectedService == null || _selectedBarber == null) return;
    setState(() {
      _loadingSlots = true;
      _selectedSlot = null;
    });
    try {
      final res = await ref.read(publicRepositoryProvider).getBranchSlots(
            branchId: widget.branch.id,
            barberProfileId: _selectedBarber!.barberProfileId,
            offeringId: _selectedService!.offeringId,
            date: _selectedDate,
          );
      if (!mounted) return;
      final available = res.slots.where((s) => s.available).toList();
      setState(() {
        _slots = available;
        _selectedSlot = available.isNotEmpty ? available.first : null;
        _loadingSlots = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loadingSlots = false);
        AppSnackbar.showError(context, e);
      }
    }
  }

  DateTime? _computeScheduledStartAt() {
    if (_bookingType == BookingType.walkIn && _selectedSlot == null) {
      // Immediate walk-in fallback only when branch is open today
      return DateTime.now();
    }
    if (_selectedSlot == null) return null;
    final hm = DateTimeUtils.parseHourMinute(_selectedSlot!.startTime);
    if (hm == null) return null;
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      hm.hour,
      hm.minute,
    );
  }

  Future<void> _confirmAndCreate() async {
    if (_selectedService == null || _selectedBarber == null) return;
    final scheduledAt = _computeScheduledStartAt();
    if (scheduledAt == null) {
      AppSnackbar.showError(context, 'Please select an available time slot.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final booking = await ref.read(bookingRepositoryProvider).createBooking(
            branchId: widget.branch.id,
            barberProfileId: _selectedBarber!.barberProfileId,
            offeringId: _selectedService!.offeringId,
            bookingType: _bookingType,
            scheduledStartAt: scheduledAt,
            notes: _notesCtrl.text,
          );

      final walletRepo = ref.read(walletOffersRepositoryProvider);
      final couponCode = _couponCtrl.text.trim().toUpperCase();
      if (couponCode.isNotEmpty) {
        try {
          await walletRepo.applyOfferToBooking(
            bookingId: booking.id,
            couponCode: couponCode,
          );
        } catch (_) {
          // Continue booking even if promo attachment rejects or isn't required
        }
      }

      var settledViaCheckout = false;
      if (_useWallet || _useCoins) {
        try {
          final calc = await walletRepo.calculateCheckout(
            bookingId: booking.id,
            coinsToRedeem: _useCoins ? (_quote?.coinsRedeemed ?? _availableCoins) : 0,
            useWallet: _useWallet,
            paymentMethod: _paymentMethod,
          );
          final confirmed = await walletRepo.confirmCheckout(
            bookingId: booking.id,
            coinsToRedeem: calc.coinsRedeemed,
            useWallet: _useWallet,
            paymentMethod: _paymentMethod,
            idempotencyKey:
                'chk-${booking.id}-${DateTime.now().millisecondsSinceEpoch}',
          );
          _quote = confirmed;
          settledViaCheckout = confirmed.remainingPayable <= 0.0;
        } on ApiException catch (e) {
          if (!e.isNotFound && mounted) {
            AppSnackbar.showError(context, e);
          }
        }
      }

      PaymentModel? payment;
      if (!settledViaCheckout) {
        payment =
            await ref.read(paymentReviewRepositoryProvider).initiatePayment(
                  bookingId: booking.id,
                  method: _paymentMethod,
                  providerReference:
                      _paymentMethod.isDigital && _utrCtrl.text.trim().isNotEmpty
                          ? _utrCtrl.text.trim()
                          : null,
                );

        // Audit Finding #4: `/confirm` only accepts digital methods (UPI/CARD/ONLINE)
        if (_paymentMethod.isDigital && _utrCtrl.text.trim().isNotEmpty) {
          payment = await ref
              .read(paymentReviewRepositoryProvider)
              .confirmDigitalPayment(
                paymentId: payment.id,
                providerReference: _utrCtrl.text.trim(),
              );
        }
      }

      if (!mounted) return;
      setState(() {
        _createdBooking = booking;
        _createdPayment = payment;
        _submitting = false;
        _reverse = false;
        _step = 4;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        AppSnackbar.showError(context, e);
      }
    }
  }

  void _goStep(int next) {
    setState(() {
      _reverse = next < _step;
      _step = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final resp = Responsive.of(context);

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: resp.isCompact ? double.infinity : 680,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _step == 4
                                ? 'Booking Confirmed!'
                                : 'Book at ${widget.branch.branchName}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (_step < 4)
                            Text(
                              'Step ${_step + 1} of 4 • ${['Select Service', 'Choose Stylist', 'Date & Slot', 'Checkout'][_step]}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              if (_step < 4)
                LinearProgressIndicator(
                  value: (_step + 1) / 4,
                  minHeight: 3,
                ),
              Expanded(
                child: PageTransitionSwitcher(
                  reverse: _reverse,
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, primary, secondary) =>
                      SharedAxisTransition(
                    animation: primary,
                    secondaryAnimation: secondary,
                    transitionType: SharedAxisTransitionType.horizontal,
                    child: child,
                  ),
                  child: switch (_step) {
                    0 => _buildServiceStep(),
                    1 => _buildBarberStep(),
                    2 => _buildSlotStep(),
                    3 => _buildCheckoutStep(),
                    _ => _buildSuccessPass(),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceStep() {
    return ListView.separated(
      key: const ValueKey('step-service'),
      padding: const EdgeInsets.all(18),
      itemCount: widget.services.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final s = widget.services[index];
        final selected = _selectedService?.offeringId == s.offeringId;
        final cs = Theme.of(context).colorScheme;
        return Card(
          color: selected ? cs.primaryContainer.withValues(alpha: 0.45) : null,
          child: ListTile(
            enabled: s.isAvailable,
            title: Text(s.serviceName,
                style: Theme.of(context).textTheme.titleMedium),
            subtitle: Text('${s.category} • ${s.durationMinutes} min'),
            trailing: Text(
              CurrencyUtils.formatInr(s.price),
              style: TextStyle(
                color: cs.primary,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            onTap: () {
              setState(() => _selectedService = s);
              _loadCapableBarbers(s.offeringId);
              _goStep(1);
            },
          ),
        );
      },
    );
  }

  Widget _buildBarberStep() {
    if (_loadingBarbers) {
      return const Center(
        key: ValueKey('barbers-loading'),
        child: CircularProgressIndicator(),
      );
    }

    if (_capableBarbers.isEmpty) {
      return Center(
        key: const ValueKey('barbers-empty'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_off_outlined, size: 42),
              const SizedBox(height: 12),
              const Text(
                'No stylist at this branch currently offers this service.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => _goStep(0),
                child: const Text('Pick Another Service'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('step-barber'),
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(18),
            itemCount: _capableBarbers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final b = _capableBarbers[index];
              final selected =
                  _selectedBarber?.barberProfileId == b.barberProfileId;
              final cs = Theme.of(context).colorScheme;
              return Card(
                color: selected
                    ? cs.primaryContainer.withValues(alpha: 0.45)
                    : null,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: SalonAvatarImage(
                    name: b.name,
                    imageUrl: b.profileImageUrl,
                    size: 48,
                    isCircle: true,
                  ),
                  title: Text(b.name,
                      style: Theme.of(context).textTheme.titleMedium),
                  subtitle: Text('${b.experienceYears} yrs experience'),
                  trailing: StatusPill(
                    label: b.liveStatus.label,
                    color: barberLiveStatusColor(b.liveStatus),
                  ),
                  onTap: () {
                    setState(() => _selectedBarber = b);
                    _loadSlots();
                    _goStep(2);
                  },
                ),
              );
            },
          ),
        ),
        _stepNavBar(onBack: () => _goStep(0)),
      ],
    );
  }

  Widget _buildSlotStep() {
    final today = DateTime.now();
    final dates = List.generate(
      14,
      (i) => DateTime(today.year, today.month, today.day).add(Duration(days: i)),
    );

    if (!_walkInAllowed && _bookingType == BookingType.walkIn) {
      _bookingType = BookingType.preBooking;
    }

    return Column(
      key: const ValueKey('step-slot'),
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text('Booking Mode',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<BookingType>(
                segments: [
                  const ButtonSegment(
                    value: BookingType.preBooking,
                    icon: Icon(Icons.calendar_month_rounded),
                    label: Text('Pre-Book'),
                  ),
                  ButtonSegment(
                    value: BookingType.walkIn,
                    enabled: _walkInAllowed,
                    icon: const Icon(Icons.directions_walk_rounded),
                    label: const Text('Walk-In Today'),
                  ),
                ],
                selected: {_bookingType},
                onSelectionChanged: (s) =>
                    setState(() => _bookingType = s.first),
              ),
              if (!widget.branch.isOpen)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Walk-In is disabled because this branch is currently closed. You can pre-book upcoming slots.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 18),
              Text('Select Date',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: dates.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final d = dates[index];
                    final selected =
                        DateTimeUtils.isSameCalendarDay(d, _selectedDate);
                    final cs = Theme.of(context).colorScheme;
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() {
                          _selectedDate = d;
                          if (!DateTimeUtils.isSameCalendarDay(
                              d, DateTime.now())) {
                            _bookingType = BookingType.preBooking;
                          }
                        });
                        _loadSlots();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 68,
                        decoration: BoxDecoration(
                          color: selected
                              ? cs.primary
                              : cs.surfaceContainerHighest
                                  .withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              index == 0
                                  ? 'Today'
                                  : DateTimeUtils.displayShortDate(d)
                                      .split(' ')
                                      .last,
                              style: TextStyle(
                                fontSize: 11,
                                color: selected
                                    ? Colors.white70
                                    : cs.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${d.day}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: selected ? Colors.white : cs.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text('Available Slots (15m)',
                      style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  if (_loadingSlots)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (!_loadingSlots && _slots.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _bookingType == BookingType.walkIn
                          ? 'No 15-min pre-slots left, or you can join Walk-In immediately.'
                          : 'No open slots on this date for ${_selectedBarber?.name}. Try another date or stylist.',
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _slots.map((slot) {
                    final selected =
                        _selectedSlot?.startTime == slot.startTime;
                    return ChoiceChip(
                      selected: selected,
                      label: Text(DateTimeUtils.formatTimeString(slot.startTime)),
                      onSelected: (_) => setState(() => _selectedSlot = slot),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 18),
              TextField(
                controller: _notesCtrl,
                maxLength: 500,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes for Stylist (optional)',
                  hintText: 'Any preferred style, fade, or length...',
                ),
              ),
            ],
          ),
        ),
        _stepNavBar(
          onBack: () => _goStep(1),
          onNext: (_selectedSlot != null || _bookingType == BookingType.walkIn)
              ? () => _goStep(3)
              : null,
          nextLabel: 'Continue to Checkout',
        ),
      ],
    );
  }

  Widget _buildCheckoutStep() {
    final s = _selectedService!;
    final b = _selectedBarber!;
    final scheduledAt = _computeScheduledStartAt();

    return Column(
      key: const ValueKey('step-checkout'),
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.salon.name,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(widget.branch.branchName,
                          style: Theme.of(context).textTheme.bodySmall),
                      const Divider(height: 20),
                      _summaryRow('Service', s.serviceName),
                      _summaryRow('Stylist', b.name),
                      _summaryRow('Type', _bookingType.label),
                      _summaryRow(
                        'Time',
                        DateTimeUtils.displayDateTime(scheduledAt),
                      ),
                      _summaryRow('Duration', '${s.durationMinutes} min'),
                      const Divider(height: 20),
                      if (_quote != null) ...[
                        _summaryRow(
                          'Service Amount',
                          CurrencyUtils.formatInr(_quote!.serviceAmount),
                        ),
                        if (_quote!.discountAmount > 0)
                          _summaryRow(
                            'Offer (${_quote!.appliedOfferCode ?? 'Applied'})',
                            '-${CurrencyUtils.formatInr(_quote!.discountAmount)}',
                          ),
                        if (_quote!.coinsDiscountAmount > 0)
                          _summaryRow(
                            'Coins (${_quote!.coinsRedeemed})',
                            '-${CurrencyUtils.formatInr(_quote!.coinsDiscountAmount)}',
                          ),
                        if (_quote!.walletAmountUsed > 0)
                          _summaryRow(
                            'Wallet Used',
                            '-${CurrencyUtils.formatInr(_quote!.walletAmountUsed)}',
                          ),
                        _summaryRow(
                          'Remaining Payable',
                          CurrencyUtils.formatInr(_quote!.remainingPayable),
                          bold: true,
                        ),
                      ] else
                        _summaryRow(
                          'Final Payable',
                          CurrencyUtils.formatInr(s.price),
                          bold: true,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              AppFormSection(
                title: 'Offers, Wallet & Coins',
                subtitle: 'Verified dynamically by backend rules',
                icon: Icons.local_offer_outlined,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _couponCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Coupon Code',
                            hintText: 'Optional code',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: _quoting ? null : _fetchCheckoutQuote,
                        child: Text(_quoting ? '...' : 'Apply'),
                      ),
                    ],
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use Available Wallet Balance'),
                    value: _useWallet,
                    onChanged: (v) {
                      setState(() => _useWallet = v);
                      _fetchCheckoutQuote();
                    },
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Redeem Eligible KurlySaloon Coins'),
                    value: _useCoins,
                    onChanged: (v) {
                      setState(() => _useCoins = v);
                      _fetchCheckoutQuote();
                    },
                  ),
                  if (_quoteNotice != null)
                    Text(
                      _quoteNotice!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Payment Method',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PaymentMethod.values.map((m) {
                  return ChoiceChip(
                    selected: _paymentMethod == m,
                    label: Text(m.label),
                    onSelected: (_) => setState(() => _paymentMethod = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              if (_paymentMethod.isDigital)
                TextField(
                  controller: _utrCtrl,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Payment / Transaction Reference (optional)',
                    hintText: 'Enter UTR / Txn ID to confirm immediately',
                    prefixIcon: Icon(Icons.receipt_long_outlined),
                  ),
                )
              else
                Card(
                  color: AppColors.info.withValues(alpha: 0.08),
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Cash & Pay-at-Salon payments are settled directly at the branch front desk.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _stepNavBar(
          onBack: _submitting ? null : () => _goStep(2),
          onNext: _submitting ? null : _confirmAndCreate,
          nextLabel: _submitting ? 'Confirming...' : 'Confirm Booking',
        ),
      ],
    );
  }

  Widget _buildSuccessPass() {
    final booking = _createdBooking!;
    final payment = _createdPayment;

    return ListView(
      key: const ValueKey('step-success'),
      padding: const EdgeInsets.all(22),
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                ),
              ],
            ),
            child: QrImageView(
              data: booking.bookingReference.isNotEmpty
                  ? booking.bookingReference
                  : booking.id,
              size: 164,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: StatusPill(
            label: booking.status.label,
            color: bookingStatusColor(booking.status),
            pulse: true,
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            'Ref: ${booking.bookingReference}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _summaryRow('Service', booking.serviceName ?? '-'),
                _summaryRow('Stylist', booking.barberName ?? '-'),
                _summaryRow(
                  'Scheduled',
                  DateTimeUtils.displayDateTime(booking.scheduledStartAt),
                ),
                if (payment != null)
                  _summaryRow(
                    'Payment',
                    '${payment.paymentMethod.label} • ${payment.status.label}',
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            context.go('/bookings');
          },
          icon: const Icon(Icons.calendar_month_rounded),
          label: const Text('Go to My Bookings'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            context.push('/qr-scanner', extra: booking);
          },
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: const Text('Scan Barber Session QR'),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return AppKeyValueRow(label: label, value: value, bold: bold);
  }

  Widget _stepNavBar({
    VoidCallback? onBack,
    VoidCallback? onNext,
    String nextLabel = 'Next',
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          if (onBack != null)
            OutlinedButton(
              onPressed: onBack,
              child: const Text('Back'),
            ),
          const Spacer(),
          if (onNext != null)
            FilledButton(
              onPressed: onNext,
              child: Text(nextLabel),
            ),
        ],
      ),
    );
  }
}
