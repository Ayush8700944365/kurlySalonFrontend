import 'dart:math' as math;

class SmartEtaSummary {
  const SmartEtaSummary({
    this.distanceKm,
    this.travelMinutes,
    this.queuePosition,
    required this.estimatedWaitMinutes,
    required this.estimatedBarberReadyAt,
    this.suggestedLeaveAt,
    this.shouldLeaveNow = false,
  });

  final double? distanceKm;
  final int? travelMinutes;
  final int? queuePosition;
  final int estimatedWaitMinutes;
  final DateTime estimatedBarberReadyAt;
  final DateTime? suggestedLeaveAt;
  final bool shouldLeaveNow;
}

class SmartEtaService {
  SmartEtaService._();

  /// Haversine formula in kilometers.
  static double calculateDistanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Estimates city travel time (~5 km/h walk under 0.8 km, ~24 km/h urban transit otherwise).
  static int estimateTravelMinutes(double distanceKm) {
    if (distanceKm <= 0.1) return 2;
    if (distanceKm < 0.8) {
      return math.max(3, ((distanceKm / 5.0) * 60).round());
    }
    return math.max(4, ((distanceKm / 24.0) * 60).round() + 3);
  }

  static SmartEtaSummary compute({
    double? distanceKm,
    required int estimatedWaitMinutes,
    int? queuePosition,
    int leadBufferMinutes = 5,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final wait = math.max(0, estimatedWaitMinutes);
    final readyAt = current.add(Duration(minutes: wait));
    final travelMin =
        distanceKm != null ? estimateTravelMinutes(distanceKm) : null;

    DateTime? leaveAt;
    var leaveNow = false;
    if (travelMin != null) {
      leaveAt = readyAt.subtract(
        Duration(minutes: travelMin + leadBufferMinutes),
      );
      if (!leaveAt.isAfter(current)) {
        leaveAt = current;
        leaveNow = true;
      }
    }

    return SmartEtaSummary(
      distanceKm: distanceKm,
      travelMinutes: travelMin,
      queuePosition: queuePosition,
      estimatedWaitMinutes: wait,
      estimatedBarberReadyAt: readyAt,
      suggestedLeaveAt: leaveAt,
      shouldLeaveNow: leaveNow,
    );
  }
}
