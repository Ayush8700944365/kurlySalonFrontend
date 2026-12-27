import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QrSessionPayload {
  const QrSessionPayload({
    required this.bookingId,
    required this.bookingReference,
    required this.branchId,
    required this.barberProfileId,
    this.salonId,
    required this.nonce,
    required this.issuedAtMs,
    required this.expiresAtMs,
  });

  final String bookingId;
  final String bookingReference;
  final String branchId;
  final String barberProfileId;
  final String? salonId;
  final String nonce;
  final int issuedAtMs;
  final int expiresAtMs;

  bool get isExpired => DateTime.now().millisecondsSinceEpoch > expiresAtMs;

  int get secondsRemaining {
    final diff =
        ((expiresAtMs - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
    return diff < 0 ? 0 : diff;
  }

  String encode() => jsonEncode({
        'v': 1,
        'type': 'KURLY_SESSION_QR',
        'bookingId': bookingId,
        'bookingReference': bookingReference,
        'branchId': branchId,
        'barberProfileId': barberProfileId,
        if (salonId != null) 'salonId': salonId,
        'nonce': nonce,
        'issuedAtMs': issuedAtMs,
        'expiresAtMs': expiresAtMs,
      });

  static QrSessionPayload createDynamic({
    required String bookingId,
    required String bookingReference,
    required String branchId,
    required String barberProfileId,
    String? salonId,
    Duration ttl = const Duration(minutes: 5),
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rng = Random.secure();
    final nonce = List.generate(
      12,
      (_) => rng.nextInt(16).toRadixString(16),
    ).join();
    return QrSessionPayload(
      bookingId: bookingId,
      bookingReference: bookingReference,
      branchId: branchId,
      barberProfileId: barberProfileId,
      salonId: salonId,
      nonce: nonce,
      issuedAtMs: now,
      expiresAtMs: now + ttl.inMilliseconds,
    );
  }

  static QrSessionPayload? tryDecode(String raw) {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! Map) return null;
      if (decoded['type'] != 'KURLY_SESSION_QR') return null;
      final bookingId = (decoded['bookingId'] ?? '').toString();
      final ref = (decoded['bookingReference'] ?? '').toString();
      final branchId = (decoded['branchId'] ?? '').toString();
      final barberId = (decoded['barberProfileId'] ?? '').toString();
      final nonce = (decoded['nonce'] ?? '').toString();
      final issued = (decoded['issuedAtMs'] as num?)?.toInt();
      final expires = (decoded['expiresAtMs'] as num?)?.toInt();
      if (bookingId.isEmpty ||
          branchId.isEmpty ||
          barberId.isEmpty ||
          nonce.isEmpty ||
          issued == null ||
          expires == null) {
        return null;
      }
      return QrSessionPayload(
        bookingId: bookingId,
        bookingReference: ref,
        branchId: branchId,
        barberProfileId: barberId,
        salonId: decoded['salonId']?.toString(),
        nonce: nonce,
        issuedAtMs: issued,
        expiresAtMs: expires,
      );
    } catch (_) {
      return null;
    }
  }
}

class UsedQrNonceStore {
  UsedQrNonceStore(this._prefs);

  static const _storageKey = 'kurly_used_qr_nonces_v1';
  final SharedPreferences _prefs;

  bool isUsed(String nonce) {
    final list = _prefs.getStringList(_storageKey) ?? const [];
    return list.contains(nonce);
  }

  Future<void> markUsed(String nonce) async {
    final list = (_prefs.getStringList(_storageKey) ?? const []).toList();
    if (!list.contains(nonce)) {
      list.add(nonce);
      final trimmed =
          list.length > 100 ? list.skip(list.length - 100).toList() : list;
      await _prefs.setStringList(_storageKey, trimmed);
    }
  }
}

final usedQrNonceStoreProvider = Provider<UsedQrNonceStore>((ref) {
  return UsedQrNonceStore(ref.watch(sharedPreferencesProvider));
});
