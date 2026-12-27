import 'package:flutter/material.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.pulse = false,
    this.icon,
  });

  final String label;
  final Color color;
  final bool pulse;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pulse) ...[
            PulseLiveDot(color: color, size: 7),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

Color bookingStatusColor(BookingStatus status) {
  return switch (status) {
    BookingStatus.pending => AppColors.warning,
    BookingStatus.confirmed => const Color(0xFF0284C7),
    BookingStatus.checkedIn => AppColors.info,
    BookingStatus.inProgress => AppColors.primary,
    BookingStatus.completed => AppColors.success,
    BookingStatus.cancelled ||
    BookingStatus.rejected ||
    BookingStatus.noShow =>
      AppColors.error,
  };
}

Color barberLiveStatusColor(BarberLiveStatusValue status) {
  return switch (status) {
    BarberLiveStatusValue.available => AppColors.success,
    BarberLiveStatusValue.onDuty => const Color(0xFF0EA5E9),
    BarberLiveStatusValue.busy => AppColors.info,
    BarberLiveStatusValue.onBreak => AppColors.warning,
    BarberLiveStatusValue.temporarilyUnavailable => const Color(0xFFF97316),
    BarberLiveStatusValue.offDuty ||
    BarberLiveStatusValue.checkedOut =>
      const Color(0xFF64748B),
  };
}

Color salonStatusColor(SalonStatus status) {
  return switch (status) {
    SalonStatus.approved => AppColors.success,
    SalonStatus.pending => AppColors.warning,
    SalonStatus.rejected || SalonStatus.suspended => AppColors.error,
  };
}

Color paymentStatusColor(PaymentStatus status) {
  return switch (status) {
    PaymentStatus.paid => AppColors.success,
    PaymentStatus.pending => AppColors.warning,
    PaymentStatus.failed => AppColors.error,
    PaymentStatus.refunded => AppColors.info,
  };
}
