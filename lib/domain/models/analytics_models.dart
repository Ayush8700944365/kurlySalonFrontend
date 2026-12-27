/// Flexible analytics DTOs matching OwnerAnalyticsResponse,
/// BranchAnalyticsResponse, and PlatformAnalyticsResponse while staying
/// resilient to optional nested breakdowns.
class AnalyticsSummaryModel {
  const AnalyticsSummaryModel({
    required this.totalBookings,
    required this.completedBookings,
    required this.cancelledBookings,
    required this.noShowBookings,
    required this.pendingBookings,
    required this.totalRevenue,
    required this.refundedAmount,
    required this.totalSalons,
    required this.totalBranches,
    required this.totalCustomers,
    required this.totalBarbers,
    required this.averageRating,
    this.statusBreakdown = const {},
    this.revenueByMethod = const {},
    this.rawMap = const {},
  });

  final int totalBookings;
  final int completedBookings;
  final int cancelledBookings;
  final int noShowBookings;
  final int pendingBookings;
  final double totalRevenue;
  final double refundedAmount;
  final int totalSalons;
  final int totalBranches;
  final int totalCustomers;
  final int totalBarbers;
  final double averageRating;
  final Map<String, int> statusBreakdown;
  final Map<String, double> revenueByMethod;
  final Map<String, dynamic> rawMap;

  factory AnalyticsSummaryModel.fromJson(Map<String, dynamic> json) {
    int readInt(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is num) return v.toInt();
      }
      return 0;
    }

    double readDouble(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is num) return v.toDouble();
      }
      return 0.0;
    }

    final statusMap = <String, int>{};
    final rawStatus =
        json['bookingsByStatus'] ?? json['statusCounts'] ?? json['statusBreakdown'];
    if (rawStatus is Map) {
      for (final e in rawStatus.entries) {
        if (e.value is num) {
          statusMap[e.key.toString()] = (e.value as num).toInt();
        }
      }
    }

    final methodMap = <String, double>{};
    final rawMethod = json['revenueByPaymentMethod'] ?? json['paymentBreakdown'];
    if (rawMethod is Map) {
      for (final e in rawMethod.entries) {
        if (e.value is num) {
          methodMap[e.key.toString()] = (e.value as num).toDouble();
        }
      }
    }

    return AnalyticsSummaryModel(
      totalBookings: readInt(['totalBookings', 'bookingsCount']),
      completedBookings: readInt(['completedBookings', 'completedCount']),
      cancelledBookings: readInt(['cancelledBookings', 'cancelledCount']),
      noShowBookings: readInt(['noShowBookings', 'noShowCount']),
      pendingBookings: readInt(['pendingBookings', 'pendingCount']),
      totalRevenue: readDouble(['totalRevenue', 'netRevenue', 'revenue']),
      refundedAmount: readDouble(['refundedAmount', 'totalRefunded']),
      totalSalons: readInt(['totalSalons', 'salonsCount', 'approvedSalons']),
      totalBranches: readInt(['totalBranches', 'branchesCount']),
      totalCustomers: readInt(['totalCustomers', 'customersCount', 'totalUsers']),
      totalBarbers: readInt(['totalBarbers', 'barbersCount']),
      averageRating: readDouble(['averageRating', 'avgRating']),
      statusBreakdown: statusMap,
      revenueByMethod: methodMap,
      rawMap: json,
    );
  }
}
