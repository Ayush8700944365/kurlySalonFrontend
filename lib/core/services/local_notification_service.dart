import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/services/smart_eta_service.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationPreferences {
  const NotificationPreferences({
    this.turnApproaching = true,
    this.leaveNowAlerts = true,
    this.barberReadyAlerts = true,
    this.offerAndWalletAlerts = true,
    this.leadBufferMinutes = 5,
  });

  final bool turnApproaching;
  final bool leaveNowAlerts;
  final bool barberReadyAlerts;
  final bool offerAndWalletAlerts;
  final int leadBufferMinutes;

  NotificationPreferences copyWith({
    bool? turnApproaching,
    bool? leaveNowAlerts,
    bool? barberReadyAlerts,
    bool? offerAndWalletAlerts,
    int? leadBufferMinutes,
  }) {
    return NotificationPreferences(
      turnApproaching: turnApproaching ?? this.turnApproaching,
      leaveNowAlerts: leaveNowAlerts ?? this.leaveNowAlerts,
      barberReadyAlerts: barberReadyAlerts ?? this.barberReadyAlerts,
      offerAndWalletAlerts: offerAndWalletAlerts ?? this.offerAndWalletAlerts,
      leadBufferMinutes: leadBufferMinutes ?? this.leadBufferMinutes,
    );
  }
}

class NotificationPreferencesNotifier
    extends StateNotifier<NotificationPreferences> {
  NotificationPreferencesNotifier(this._prefs)
      : super(
          NotificationPreferences(
            turnApproaching: _prefs.getBool(_kTurn) ?? true,
            leaveNowAlerts: _prefs.getBool(_kLeave) ?? true,
            barberReadyAlerts: _prefs.getBool(_kReady) ?? true,
            offerAndWalletAlerts: _prefs.getBool(_kOffers) ?? true,
            leadBufferMinutes: _prefs.getInt(_kBuffer) ?? 5,
          ),
        );

  static const _kTurn = 'notif_turn_approaching';
  static const _kLeave = 'notif_leave_now';
  static const _kReady = 'notif_barber_ready';
  static const _kOffers = 'notif_offers_wallet';
  static const _kBuffer = 'notif_lead_buffer';

  final SharedPreferences _prefs;

  Future<void> update(NotificationPreferences next) async {
    state = next;
    await Future.wait([
      _prefs.setBool(_kTurn, next.turnApproaching),
      _prefs.setBool(_kLeave, next.leaveNowAlerts),
      _prefs.setBool(_kReady, next.barberReadyAlerts),
      _prefs.setBool(_kOffers, next.offerAndWalletAlerts),
      _prefs.setInt(_kBuffer, next.leadBufferMinutes),
    ]);
  }
}

final notificationPreferencesProvider = StateNotifierProvider<
    NotificationPreferencesNotifier, NotificationPreferences>((ref) {
  return NotificationPreferencesNotifier(ref.watch(sharedPreferencesProvider));
});

class LocalNotificationService {
  LocalNotificationService(this._prefs);

  static const _sentKeysStorage = 'kurly_sent_queue_milestones';
  static const _leaveCountPrefix = 'kurly_leave_esc_count_';
  static const _leaveTsPrefix = 'kurly_leave_esc_ts_';
  static const Duration leaveEscalationInterval = Duration(minutes: 3);
  static const int maxLeaveEscalations = 3;
  static const _channelId = 'kurly_queue_alerts';
  static const _channelName = 'Queue & Turn Alerts';

  final SharedPreferences _prefs;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        settings: const InitializationSettings(android: androidInit),
      );
      _initialized = true;
    } catch (_) {
      // Safe fallback in widget/unit test environments
    }
  }

  Future<bool> requestPermission() async {
    try {
      final status = await Permission.notification.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  int getLeaveEscalationCount(String bookingId) =>
      _prefs.getInt('$_leaveCountPrefix$bookingId') ?? 0;

  Future<void> evaluateQueueMilestones({
    required CustomerQueueStatusResponse queue,
    required SmartEtaSummary eta,
    required NotificationPreferences prefs,
    DateTime? now,
  }) async {
    final currentTime = now ?? DateTime.now();
    final sent = (_prefs.getStringList(_sentKeysStorage) ?? const []).toSet();

    Future<void> sendOnce(String key, String title, String body) async {
      final fullKey = '${queue.bookingId}:$key';
      if (sent.contains(fullKey)) return;
      sent.add(fullKey);
      // Keep bounded history
      final trimmed = sent.length > 80
          ? sent.skip(sent.length - 80).toList()
          : sent.toList();
      await _prefs.setStringList(_sentKeysStorage, trimmed);
      await showAlert(
        id: fullKey.hashCode & 0x7FFFFFFF,
        title: title,
        body: body,
      );
    }

    if (prefs.turnApproaching &&
        queue.aheadCount > 0 &&
        queue.aheadCount <= 2) {
      await sendOnce(
        'turn_approaching',
        'Your turn is approaching',
        'Only ${queue.aheadCount} customer(s) ahead for booking ${queue.bookingReference}.',
      );
    }

    final waitingArrival = queue.status == BookingStatus.pending ||
        queue.status == BookingStatus.confirmed;
    if (prefs.leaveNowAlerts &&
        eta.shouldLeaveNow &&
        queue.aheadCount > 0 &&
        waitingArrival) {
      final countKey = '$_leaveCountPrefix${queue.bookingId}';
      final tsKey = '$_leaveTsPrefix${queue.bookingId}';
      final count = _prefs.getInt(countKey) ?? 0;
      final lastMs = _prefs.getInt(tsKey) ?? 0;
      final elapsed = currentTime.millisecondsSinceEpoch - lastMs;

      if (count < maxLeaveEscalations &&
          (count == 0 || elapsed >= leaveEscalationInterval.inMilliseconds)) {
        final nextAttempt = count + 1;
        await _prefs.setInt(countKey, nextAttempt);
        await _prefs.setInt(tsKey, currentTime.millisecondsSinceEpoch);

        final travel = eta.travelMinutes ?? 10;
        final title = switch (nextAttempt) {
          1 => 'Time to leave for the salon (1/3)',
          2 => 'Reminder (2/3): Head to the salon',
          _ => 'Final Alert (3/3): Your turn is next!',
        };
        final body = switch (nextAttempt) {
          1 =>
            'Est. wait ${queue.estimatedWaitMinutes} min • Travel ~$travel min for ${queue.bookingReference}.',
          2 =>
            'Only ${queue.aheadCount} customer(s) ahead • Please leave now for ${queue.bookingReference}.',
          _ =>
            'Turn approaching fast! Head straight to the salon to scan your QR for ${queue.bookingReference}.',
        };
        await showAlert(
          id: ('${queue.bookingId}:leave_$nextAttempt').hashCode & 0x7FFFFFFF,
          title: title,
          body: body,
        );
      }
    }

    if (prefs.barberReadyAlerts &&
        (queue.queuePosition == 1 || queue.aheadCount == 0) &&
        (queue.barberLiveStatus == BarberLiveStatusValue.available ||
            queue.status == BookingStatus.inProgress)) {
      await sendOnce(
        'barber_ready',
        'Your stylist is ready!',
        'Head to the chair or scan your barber QR for ${queue.bookingReference}.',
      );
    }
  }

  Future<void> showAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    await ensureInitialized();
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription:
              'Smart queue wait alerts and departure reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (_) {}
  }
}

final localNotificationServiceProvider =
    Provider<LocalNotificationService>((ref) {
  return LocalNotificationService(ref.watch(sharedPreferencesProvider));
});
