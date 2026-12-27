import 'package:flutter_test/flutter_test.dart';
import 'package:kurly_saloon/core/services/local_notification_service.dart';
import 'package:kurly_saloon/core/services/smart_eta_service.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/utils/location_link_parser.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/qr_session_helper.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DateTimeUtils (Audit Section 2.4)', () {
    test('formats LocalDateTime without Z or timezone offset', () {
      final dt = DateTime(2026, 12, 28, 10, 30, 5);
      expect(DateTimeUtils.formatLocalDateTime(dt), '2026-12-28T10:30:05');
      expect(DateTimeUtils.formatLocalDateTime(dt).contains('Z'), isFalse);
    });

    test('formats LocalDate and LocalTime accurately', () {
      final dt = DateTime(2026, 12, 28);
      expect(DateTimeUtils.formatLocalDate(dt), '2026-12-28');
      expect(DateTimeUtils.formatLocalTime(9, 5), '09:05:00');
      expect(DateTimeUtils.formatBranchTime(9, 5), '09:05');
      expect(DateTimeUtils.normalizeToLocalTime('09:30'), '09:30:00');
      expect(DateTimeUtils.normalizeToBranchTime('09:30:00'), '09:30');
    });
  });

  group('Validators (Audit Section 5 #2)', () {
    test('distinguishes 10-digit register phone from Indian mobile', () {
      expect(Validators.tenDigitPhone('0123456789'), isNull);
      expect(Validators.indianMobile('0123456789'), isNotNull);
      expect(Validators.indianMobile('5987654321'), isNotNull);
      expect(Validators.indianMobile('9876543210'), isNull);
    });

    test('enforces pincode cannot start with 0', () {
      expect(Validators.pincode('060001'), isNotNull);
      expect(Validators.pincode('560001'), isNull);
      expect(Validators.pincode('', allowEmpty: true), isNull);
    });

    test('validates OTP, password lengths, and service durations', () {
      expect(Validators.otp('12345'), isNotNull);
      expect(Validators.otp('123456'), isNull);
      expect(Validators.password('short', min: 8), isNotNull);
      expect(Validators.password('validpass', min: 8, max: 72), isNull);
      expect(Validators.durationMinutes('4'), isNotNull);
      expect(Validators.durationMinutes('481'), isNotNull);
      expect(Validators.durationMinutes('45'), isNull);
    });

    test('formats INR currency cleanly', () {
      expect(CurrencyUtils.formatInr(499), '₹499');
      expect(CurrencyUtils.formatInr(1250), '₹1,250');
    });

    test('validates latitude and longitude ranges', () {
      expect(Validators.latitude(''), isNotNull);
      expect(Validators.latitude('91'), isNotNull);
      expect(Validators.latitude('12.9716'), isNull);
      expect(Validators.longitude('-181'), isNotNull);
      expect(Validators.longitude('77.5946'), isNull);
    });
  });

  group('LocationLinkParser', () {
    test('parses Google Maps place URLs preferring !3d!4d exact pin', () {
      const url =
          'https://www.google.com/maps/place/Salon/@12.9000,77.5000,17z/data=!3m1!4b1!4m6!3m5!1s0x0:0x0!8m2!3d12.9716!4d77.5946';
      final parsed = LocationLinkParser.tryParse(url);
      expect(parsed?.latitude, closeTo(12.9716, 0.0001));
      expect(parsed?.longitude, closeTo(77.5946, 0.0001));
    });

    test('parses @lat,lng, ?q=lat,lng, geo: URIs, and plain pairs', () {
      final atUrl = LocationLinkParser.tryParse(
        'https://www.google.com/maps/@19.0760,72.8777,15z',
      );
      expect(atUrl?.latitude, closeTo(19.0760, 0.0001));
      expect(atUrl?.longitude, closeTo(72.8777, 0.0001));

      final qUrl = LocationLinkParser.tryParse(
        'https://maps.google.com/?q=28.6139,77.2090',
      );
      expect(qUrl?.latitude, closeTo(28.6139, 0.0001));
      expect(qUrl?.longitude, closeTo(77.2090, 0.0001));

      final geo = LocationLinkParser.tryParse('geo:18.5204,73.8567');
      expect(geo?.latitude, closeTo(18.5204, 0.0001));
      expect(geo?.longitude, closeTo(73.8567, 0.0001));

      final plain = LocationLinkParser.tryParse('12.9716, 77.5946');
      expect(plain?.latitude, closeTo(12.9716, 0.0001));
      expect(plain?.longitude, closeTo(77.5946, 0.0001));

      expect(LocationLinkParser.tryParse('95.0, 200.0'), isNull);
    });
  });

  group('SmartEtaService', () {
    test('calculates Haversine distance and travel ETA accurately', () {
      final km = SmartEtaService.calculateDistanceKm(
        12.9716,
        77.5946,
        12.9816,
        77.5946,
      );
      expect(km, greaterThan(1.0));
      expect(km, lessThan(1.3));
      final now = DateTime(2026, 12, 23, 14, 0);
      final eta = SmartEtaService.compute(
        distanceKm: km,
        estimatedWaitMinutes: 25,
        queuePosition: 2,
        leadBufferMinutes: 5,
        now: now,
      );
      expect(eta.travelMinutes, isNotNull);
      expect(eta.shouldLeaveNow, isFalse);
      expect(eta.suggestedLeaveAt, isNotNull);

      final urgent = SmartEtaService.compute(
        distanceKm: 4.0,
        estimatedWaitMinutes: 10,
        queuePosition: 1,
        leadBufferMinutes: 5,
        now: now,
      );
      expect(urgent.shouldLeaveNow, isTrue);
    });
  });

  group('QrSessionPayload & UsedQrNonceStore', () {
    test('encodes, decodes, expires, and blocks duplicate nonces', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = UsedQrNonceStore(prefs);

      final payload = QrSessionPayload.createDynamic(
        bookingId: 'bk1',
        bookingReference: 'KS-101',
        branchId: 'br1',
        barberProfileId: 'bp1',
        salonId: 's1',
      );
      expect(payload.isExpired, isFalse);
      final decoded = QrSessionPayload.tryDecode(payload.encode());
      expect(decoded?.bookingId, 'bk1');
      expect(decoded?.nonce, payload.nonce);

      expect(QrSessionPayload.tryDecode('invalid-qr'), isNull);

      final expired = QrSessionPayload.createDynamic(
        bookingId: 'bk1',
        bookingReference: 'KS-101',
        branchId: 'br1',
        barberProfileId: 'bp1',
        ttl: const Duration(seconds: -5),
      );
      expect(expired.isExpired, isTrue);

      expect(store.isUsed(payload.nonce), isFalse);
      await store.markUsed(payload.nonce);
      expect(store.isUsed(payload.nonce), isTrue);
    });
  });

  group('Wallet & Offers Models', () {
    test('parses WalletSummaryModel, OfferModel & CheckoutQuoteModel', () {
      final wallet = WalletSummaryModel.fromJson({
        'balance': 450.5,
        'coinBalance': 120,
        'earnedCoins': 200,
        'redeemedCoins': 80,
        'coinRedemptionRate': 0.25,
        'maxRedeemablePercent': 20,
      });
      expect(wallet.balance, 450.5);
      expect(wallet.coinBalance, 120);
      expect(wallet.coinRedemptionRate, 0.25);

      final offer = OfferModel.fromJson({
        'id': 'o1',
        'title': 'Festive Cut',
        'couponCode': 'FEST15',
        'discountPercentage': 15,
        'category': 'SALON',
        'endDate': '2099-01-01T00:00:00',
      });
      expect(offer.couponCode, 'FEST15');
      expect(offer.isExpired, isFalse);

      final quote = CheckoutQuoteModel.fromJson({
        'serviceAmount': 500,
        'discountAmount': 75,
        'appliedOfferCode': 'FEST15',
        'coinsRedeemed': 40,
        'coinsDiscountAmount': 10,
        'walletAmountUsed': 100,
        'remainingPayable': 315,
      });
      expect(quote.remainingPayable, 315);

      final sec16Offer = OfferModel.fromJson({
        'id': 'o2',
        'title': 'Sec 16 Offer',
        'scope': 'SALON_OFFERS',
        'discountType': 'PERCENTAGE',
        'discountValue': 25,
        'active': true,
      });
      expect(sec16Offer.category, 'SALON_OFFERS');
      expect(sec16Offer.effectivePercentage, 25);

      final coinBal = CoinBalanceModel.fromJson({
        'availableCoins': 90,
        'totalEarned': 150,
        'totalRedeemed': 60,
        'redemptionValuePerCoin': 0.5,
      });
      expect(coinBal.coinBalance, 90);
      expect(coinBal.earnedCoins, 150);
      expect(coinBal.coinRedemptionRate, 0.5);

      final session = ServiceSessionModel.fromJson({
        'sessionId': 'sess-1',
        'bookingId': 'bk-1',
        'qrToken': 'TOK_XYZ_123',
        'progressPercentage': 60,
        'status': 'IN_PROGRESS',
      });
      expect(session.isActive, isTrue);
      expect(session.progressPercentage, 60);

      final smartQueue = SmartQueueInfoModel.fromJson({
        'bookingId': 'bk-1',
        'bookingReference': 'KS-202',
        'status': 'CONFIRMED',
        'queuePosition': 2,
        'aheadCount': 1,
        'estimatedWaitMinutes': 15,
        'distanceKm': 3.2,
        'estimatedTravelMinutes': 11,
        'shouldLeaveNow': true,
      });
      expect(smartQueue.travelMinutes, 11);
      expect(smartQueue.shouldLeaveNow, isTrue);
    });
  });

  group('LocalNotificationService 3-Attempt Escalation', () {
    test('caps leave reminders at 3 attempts separated by interval and stops after check-in', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = LocalNotificationService(prefs);

      const queueConfirmed = CustomerQueueStatusResponse(
        bookingId: 'bk-esc',
        bookingReference: 'KS-ESC-1',
        status: BookingStatus.confirmed,
        queuePosition: 2,
        aheadCount: 1,
        estimatedWaitMinutes: 12,
      );
      final eta = SmartEtaSummary(
        distanceKm: 2.5,
        travelMinutes: 10,
        queuePosition: 2,
        estimatedWaitMinutes: 12,
        estimatedBarberReadyAt: DateTime(2026, 12, 25, 10, 12),
        suggestedLeaveAt: DateTime(2026, 12, 25, 10, 0),
        shouldLeaveNow: true,
      );
      const notifPrefs = NotificationPreferences();
      final t0 = DateTime(2026, 12, 25, 10, 0);

      await service.evaluateQueueMilestones(
        queue: queueConfirmed,
        eta: eta,
        prefs: notifPrefs,
        now: t0,
      );
      expect(service.getLeaveEscalationCount('bk-esc'), 1);

      // Too soon (+1 min < 3 min): should stay at 1
      await service.evaluateQueueMilestones(
        queue: queueConfirmed,
        eta: eta,
        prefs: notifPrefs,
        now: t0.add(const Duration(minutes: 1)),
      );
      expect(service.getLeaveEscalationCount('bk-esc'), 1);

      // +3 min: attempt 2
      await service.evaluateQueueMilestones(
        queue: queueConfirmed,
        eta: eta,
        prefs: notifPrefs,
        now: t0.add(const Duration(minutes: 3)),
      );
      expect(service.getLeaveEscalationCount('bk-esc'), 2);

      // +6 min: attempt 3
      await service.evaluateQueueMilestones(
        queue: queueConfirmed,
        eta: eta,
        prefs: notifPrefs,
        now: t0.add(const Duration(minutes: 6)),
      );
      expect(service.getLeaveEscalationCount('bk-esc'), 3);

      // +12 min: stays strictly capped at 3
      await service.evaluateQueueMilestones(
        queue: queueConfirmed,
        eta: eta,
        prefs: notifPrefs,
        now: t0.add(const Duration(minutes: 12)),
      );
      expect(service.getLeaveEscalationCount('bk-esc'), 3);

      // Checked-in booking never triggers leave escalation even at count 0
      const checkedInQueue = CustomerQueueStatusResponse(
        bookingId: 'bk-checked',
        bookingReference: 'KS-CHK-1',
        status: BookingStatus.checkedIn,
        queuePosition: 1,
        aheadCount: 1,
        estimatedWaitMinutes: 8,
      );
      await service.evaluateQueueMilestones(
        queue: checkedInQueue,
        eta: eta,
        prefs: notifPrefs,
        now: t0,
      );
      expect(service.getLeaveEscalationCount('bk-checked'), 0);
    });
  });
}
