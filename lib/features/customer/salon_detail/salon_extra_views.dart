import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/salon_avatar_image.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:url_launcher/url_launcher.dart';

class BranchDetailsScreen extends StatelessWidget {
  const BranchDetailsScreen({
    super.key,
    required this.branch,
    this.salonName,
  });

  final BranchModel branch;
  final String? salonName;

  Future<void> _launchDirections() async {
    if (branch.latitude == null || branch.longitude == null) return;
    final lat = branch.latitude!;
    final lng = branch.longitude!;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final fullAddr = [
      branch.address,
      branch.city,
      branch.state,
      branch.pincode,
    ].where((e) => e != null && e.trim().isNotEmpty).join(', ');

    return Scaffold(
      appBar: AppBar(title: Text(branch.branchName)),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: [
              AppSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.mintTint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.store_mall_directory_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                branch.branchName,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              if (salonName != null && salonName!.isNotEmpty)
                                Text(
                                  salonName!,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        StatusPill(
                          label: branch.isOpen ? 'OPEN' : 'CLOSED',
                          color: branch.isOpen
                              ? AppColors.success
                              : AppColors.error,
                          pulse: branch.isOpen,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(),
                    AppKeyValueRow(
                      label: 'Address',
                      value: fullAddr.isEmpty ? 'Not specified' : fullAddr,
                    ),
                    AppKeyValueRow(
                      label: 'Operating Hours',
                      value:
                          '${DateTimeUtils.formatTimeString(branch.openingTime)} - ${DateTimeUtils.formatTimeString(branch.closingTime)}',
                    ),
                    if (branch.phone != null && branch.phone!.isNotEmpty)
                      AppKeyValueRow(label: 'Phone', value: branch.phone!),
                    if (branch.email != null && branch.email!.isNotEmpty)
                      AppKeyValueRow(label: 'Email', value: branch.email!),
                    AppKeyValueRow(
                      label: 'Branch Status',
                      value: branch.isActive ? 'Active' : 'Inactive',
                      valueColor:
                          branch.isActive ? AppColors.success : AppColors.error,
                    ),
                    if (branch.latitude != null && branch.longitude != null)
                      AppKeyValueRow(
                        label: 'Coordinates',
                        value:
                            '${branch.latitude!.toStringAsFixed(5)}, ${branch.longitude!.toStringAsFixed(5)}',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (branch.latitude != null && branch.longitude != null)
                FilledButton.icon(
                  onPressed: _launchDirections,
                  icon: const Icon(Icons.directions_rounded),
                  label: const Text('Open Branch Location in Maps'),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back to Services & Booking'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BarberProfileScreen extends StatelessWidget {
  const BarberProfileScreen({
    super.key,
    required this.barber,
    this.salonId,
  });

  final BarberModel barber;
  final String? salonId;

  @override
  Widget build(BuildContext context) {
    final statusColor = barberLiveStatusColor(barber.liveStatus);
    return Scaffold(
      appBar: AppBar(title: Text(barber.name)),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: [
              AppSurfaceCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        SalonAvatarImage(
                          name: barber.name,
                          imageUrl: barber.profileImageUrl,
                          size: 68,
                          isCircle: true,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                barber.name,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${barber.experienceYears} years experience',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 8),
                              StatusPill(
                                label: barber.liveStatus.label,
                                color: statusColor,
                                pulse: barber.liveStatus ==
                                    BarberLiveStatusValue.available,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (barber.bio != null && barber.bio!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Divider(),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          barber.bio!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                    if (barber.specializations.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: barber.specializations
                              .map((s) => Chip(label: Text(s)))
                              .toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (barber.daySchedules.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                AppFormSection(
                  title: 'Weekly Shift Schedule',
                  icon: Icons.schedule_rounded,
                  children: barber.daySchedules
                      .map(
                        (d) => AppKeyValueRow(
                          label: d.dayOfWeek,
                          value:
                              '${DateTimeUtils.formatTimeString(d.openingTime)} - ${DateTimeUtils.formatTimeString(d.closingTime)}',
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: () {
                  if (salonId != null && salonId!.isNotEmpty) {
                    context.go('/salon/$salonId');
                  } else {
                    Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.calendar_today_rounded),
                label: const Text('Return to Salon & Book'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
