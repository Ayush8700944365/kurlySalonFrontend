import 'package:flutter/material.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';

class SalonApprovalStatusScreen extends StatelessWidget {
  const SalonApprovalStatusScreen({super.key, required this.salon});

  final SalonModel salon;

  @override
  Widget build(BuildContext context) {
    final approved = salon.status == SalonStatus.approved;
    final color = salonStatusColor(salon.status);
    final explanation = switch (salon.status) {
      SalonStatus.approved =>
        'Your salon has been verified and approved by platform administrators. Branches and live open switches can now accept customer bookings.',
      SalonStatus.pending =>
        'Your salon registration is awaiting platform Admin approval. While pending, customers cannot book or view your salon in public search.',
      SalonStatus.rejected =>
        'This salon registration was rejected by Admin review. Review your address, coordinates, contact info, and re-submit updates.',
      SalonStatus.suspended =>
        'Operations for this salon are currently suspended. Contact platform support for reinstatement.',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Salon Approval Status')),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 640,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: [
              AppSurfaceCard(
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        approved
                            ? Icons.verified_rounded
                            : Icons.hourglass_bottom_rounded,
                        size: 38,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      salon.name,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    StatusPill(label: salon.status.label, color: color),
                    const SizedBox(height: 12),
                    Text(
                      explanation,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormSection(
                title: 'Registered Compliance Checks',
                icon: Icons.fact_check_outlined,
                children: [
                  AppKeyValueRow(
                    label: 'Location Coordinates',
                    value: (salon.latitude != null && salon.longitude != null)
                        ? 'Verified (${salon.latitude!.toStringAsFixed(4)}, ${salon.longitude!.toStringAsFixed(4)})'
                        : 'Missing coordinates',
                    valueColor: (salon.latitude != null &&
                            salon.longitude != null)
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                  AppKeyValueRow(
                    label: 'Business Hours',
                    value:
                        '${DateTimeUtils.formatTimeString(salon.openingTime)} - ${DateTimeUtils.formatTimeString(salon.closingTime)}',
                  ),
                  AppKeyValueRow(
                    label: 'City / Region',
                    value: '${salon.city ?? '-'}, ${salon.state ?? '-'}',
                  ),
                  AppKeyValueRow(
                    label: 'Live Operating State',
                    value: salon.isOpen ? 'Open for Bookings' : 'Closed',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
