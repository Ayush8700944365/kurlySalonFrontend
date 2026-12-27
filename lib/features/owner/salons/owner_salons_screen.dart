import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/location_picker_fields.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';

class OwnerSalonsScreen extends ConsumerStatefulWidget {
  const OwnerSalonsScreen({super.key});

  @override
  ConsumerState<OwnerSalonsScreen> createState() => _OwnerSalonsScreenState();
}

class _OwnerSalonsScreenState extends ConsumerState<OwnerSalonsScreen> {
  List<SalonModel> _salons = [];
  Map<String, List<BranchModel>> _branchesBySalon = {};
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(ownerSalonRepositoryProvider);
      final salons = await repo.getMySalons();
      final branchMap = <String, List<BranchModel>>{};
      for (final s in salons) {
        branchMap[s.id] = await repo.getBranchesBySalon(s.id);
      }
      if (!mounted) return;
      setState(() {
        _salons = salons;
        _branchesBySalon = branchMap;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _openSalonForm([SalonModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? '');
    final stateCtrl = TextEditingController(text: existing?.state ?? '');
    final pinCtrl = TextEditingController(text: existing?.pincode ?? '');
    final latCtrl = TextEditingController(
      text: existing?.latitude?.toString() ?? '',
    );
    final lngCtrl = TextEditingController(
      text: existing?.longitude?.toString() ?? '',
    );
    final openCtrl =
        TextEditingController(text: existing?.openingTime ?? '09:00:00');
    final closeCtrl =
        TextEditingController(text: existing?.closingTime ?? '21:00:00');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        final inset = MediaQuery.viewInsetsOf(ctx).bottom;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Register New Salon' : 'Edit Salon',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: nameCtrl,
                  validator: (v) =>
                      Validators.requiredText(v, 'Salon name', min: 2, max: 100),
                  decoration: const InputDecoration(labelText: 'Salon Name'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: descCtrl,
                  maxLength: 500,
                  decoration:
                      const InputDecoration(labelText: 'Description (optional)'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  validator: Validators.indianMobile,
                  decoration: const InputDecoration(
                    labelText: 'Mobile (10 digits starting 6–9)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                  decoration: const InputDecoration(labelText: 'Salon Email'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: addrCtrl,
                  validator: (v) =>
                      Validators.requiredText(v, 'Address', max: 250),
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: cityCtrl,
                        validator: (v) => Validators.requiredText(v, 'City'),
                        decoration: const InputDecoration(labelText: 'City'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: stateCtrl,
                        validator: (v) => Validators.requiredText(v, 'State'),
                        decoration: const InputDecoration(labelText: 'State'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  validator: (v) => Validators.pincode(v),
                  decoration: const InputDecoration(
                    labelText: 'Pincode (6 digits)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                LocationPickerFields(
                  latController: latCtrl,
                  lngController: lngCtrl,
                  addressController: addrCtrl,
                  cityController: cityCtrl,
                  stateController: stateCtrl,
                  pincodeController: pinCtrl,
                  requiredCoordinates: true,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: openCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Opening (HH:mm:ss)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: closeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Closing (HH:mm:ss)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final lat = double.tryParse(latCtrl.text.trim());
                    final lng = double.tryParse(lngCtrl.text.trim());
                    try {
                      final repo = ref.read(ownerSalonRepositoryProvider);
                      if (existing == null) {
                        await repo.createSalon(
                          name: nameCtrl.text,
                          description: descCtrl.text,
                          phone: phoneCtrl.text,
                          email: emailCtrl.text,
                          address: addrCtrl.text,
                          city: cityCtrl.text,
                          state: stateCtrl.text,
                          pincode: pinCtrl.text,
                          latitude: lat,
                          longitude: lng,
                          openingTime: openCtrl.text,
                          closingTime: closeCtrl.text,
                        );
                      } else {
                        await repo.updateSalon(
                          existing.id,
                          name: nameCtrl.text,
                          description: descCtrl.text,
                          phone: phoneCtrl.text,
                          email: emailCtrl.text,
                          address: addrCtrl.text,
                          city: cityCtrl.text,
                          state: stateCtrl.text,
                          pincode: pinCtrl.text,
                          latitude: lat,
                          longitude: lng,
                          openingTime: openCtrl.text,
                          closingTime: closeCtrl.text,
                        );
                      }
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        AppSnackbar.showSuccess(
                          ctx,
                          existing == null
                              ? 'Salon created (Pending admin approval)'
                              : 'Salon updated',
                        );
                      }
                      await _load();
                    } catch (e) {
                      if (ctx.mounted) AppSnackbar.showError(ctx, e);
                    }
                  },
                  child: Text(existing == null ? 'Create Salon' : 'Save'),
                ),
              ],
            ),
          ),
        );
      },
    );

    nameCtrl.dispose();
    descCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    addrCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
    openCtrl.dispose();
    closeCtrl.dispose();
  }

  Future<void> _openBranchForm(SalonModel salon, [BranchModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.branchName ?? '');
    final phoneCtrl =
        TextEditingController(text: existing?.phone ?? salon.phone ?? '');
    final emailCtrl =
        TextEditingController(text: existing?.email ?? salon.email ?? '');
    final addrCtrl =
        TextEditingController(text: existing?.address ?? salon.address ?? '');
    final cityCtrl =
        TextEditingController(text: existing?.city ?? salon.city ?? '');
    final stateCtrl =
        TextEditingController(text: existing?.state ?? salon.state ?? '');
    final pinCtrl =
        TextEditingController(text: existing?.pincode ?? salon.pincode ?? '');
    final latCtrl = TextEditingController(
      text: (existing?.latitude ?? salon.latitude)?.toString() ?? '',
    );
    final lngCtrl = TextEditingController(
      text: (existing?.longitude ?? salon.longitude)?.toString() ?? '',
    );
    final openCtrl = TextEditingController(text: existing?.openingTime ?? '09:00');
    final closeCtrl = TextEditingController(text: existing?.closingTime ?? '21:00');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        final inset = MediaQuery.viewInsetsOf(ctx).bottom;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null
                      ? 'Add Branch to ${salon.name}'
                      : 'Edit Branch',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: nameCtrl,
                  validator: (v) => Validators.requiredText(v, 'Branch name'),
                  decoration: const InputDecoration(labelText: 'Branch Name'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  validator: Validators.indianMobile,
                  decoration: const InputDecoration(
                    labelText: 'Mobile (10 digits starting 6–9)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                  decoration: const InputDecoration(labelText: 'Branch Email'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: addrCtrl,
                  validator: (v) => Validators.requiredText(v, 'Address'),
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: cityCtrl,
                        validator: (v) => Validators.requiredText(v, 'City'),
                        decoration: const InputDecoration(labelText: 'City'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: stateCtrl,
                        validator: (v) => Validators.requiredText(v, 'State'),
                        decoration: const InputDecoration(labelText: 'State'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  validator: (v) => Validators.pincode(v),
                  decoration: const InputDecoration(
                    labelText: 'Pincode (6 digits)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                LocationPickerFields(
                  latController: latCtrl,
                  lngController: lngCtrl,
                  addressController: addrCtrl,
                  cityController: cityCtrl,
                  stateController: stateCtrl,
                  pincodeController: pinCtrl,
                  requiredCoordinates: true,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: openCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Opening (HH:mm)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: closeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Closing (HH:mm)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final lat = double.tryParse(latCtrl.text.trim());
                    final lng = double.tryParse(lngCtrl.text.trim());
                    try {
                      final repo = ref.read(ownerSalonRepositoryProvider);
                      if (existing == null) {
                        await repo.createBranch(
                          salon.id,
                          branchName: nameCtrl.text,
                          phone: phoneCtrl.text,
                          email: emailCtrl.text,
                          address: addrCtrl.text,
                          city: cityCtrl.text,
                          state: stateCtrl.text,
                          pincode: pinCtrl.text,
                          latitude: lat,
                          longitude: lng,
                          openingTime: openCtrl.text,
                          closingTime: closeCtrl.text,
                        );
                      } else {
                        await repo.updateBranch(
                          existing.id,
                          branchName: nameCtrl.text,
                          phone: phoneCtrl.text,
                          email: emailCtrl.text,
                          address: addrCtrl.text,
                          city: cityCtrl.text,
                          state: stateCtrl.text,
                          pincode: pinCtrl.text,
                          latitude: lat,
                          longitude: lng,
                          openingTime: openCtrl.text,
                          closingTime: closeCtrl.text,
                        );
                      }
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        AppSnackbar.showSuccess(ctx, 'Branch saved!');
                      }
                      await _load();
                    } catch (e) {
                      if (ctx.mounted) AppSnackbar.showError(ctx, e);
                    }
                  },
                  child: const Text('Save Branch'),
                ),
              ],
            ),
          ),
        );
      },
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    addrCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
    openCtrl.dispose();
    closeCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(ownerSalonRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Salons & Branches'),
        actions: [
          IconButton(
            tooltip: 'Add Salon',
            onPressed: () => _openSalonForm(),
            icon: const Icon(Icons.add_business_outlined),
          ),
          const NotificationBellButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSalonForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Salon'),
      ),
      body: _loading
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: ShimmerListPlaceholder(count: 3, height: 150),
            )
          : _error != null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : _salons.isEmpty
                  ? EmptyStateView(
                      icon: Icons.storefront_outlined,
                      title: 'Register Your First Salon',
                      subtitle:
                          'Add your salon profile and branches to start receiving customer bookings.',
                      actionLabel: 'Create Salon',
                      onAction: () => _openSalonForm(),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ResponsiveContainer(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(0, 12, 0, 96),
                          itemCount: _salons.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, i) {
                            final salon = _salons[i];
                            final branches = _branchesBySalon[salon.id] ?? [];
                            final approved =
                                salon.status == SalonStatus.approved;
                            return AppSurfaceCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              salon.name,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleLarge,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${salon.city ?? ''}, ${salon.state ?? ''} • ${DateTimeUtils.formatTimeString(salon.openingTime)}–${DateTimeUtils.formatTimeString(salon.closingTime)}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        onTap: () => context.push(
                                          '/owner/salon-approval',
                                          extra: salon,
                                        ),
                                        child: StatusPill(
                                          label: salon.status.label,
                                          color:
                                              salonStatusColor(salon.status),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      StatusPill(
                                        label: salon.isOpen
                                            ? 'Live: OPEN'
                                            : 'Live: CLOSED',
                                        color: salon.isOpen
                                            ? AppColors.success
                                            : AppColors.warning,
                                      ),
                                      StatusPill(
                                        label: '${branches.length} Branches',
                                        color: AppColors.primary,
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.verified_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Approval Status'),
                                        onPressed: () => context.push(
                                          '/owner/salon-approval',
                                          extra: salon,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SwitchListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title: const Text('Salon Open'),
                                          subtitle: approved
                                              ? null
                                              : const Text(
                                                  'Requires Admin APPROVAL to open',
                                                  style:
                                                      TextStyle(fontSize: 11),
                                                ),
                                          value: salon.isOpen,
                                          onChanged: approved
                                              ? (v) async {
                                                  try {
                                                    await repo
                                                        .setSalonLiveStatus(
                                                            salon.id, v);
                                                    await _load();
                                                  } catch (e) {
                                                    if (context.mounted) {
                                                      AppSnackbar.showError(
                                                          context, e);
                                                    }
                                                  }
                                                }
                                              : null,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit Salon',
                                        onPressed: () =>
                                            _openSalonForm(salon),
                                        icon:
                                            const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete Salon',
                                        onPressed: () async {
                                          try {
                                            await repo.deleteSalon(salon.id);
                                            if (context.mounted) {
                                              AppSnackbar.showSuccess(
                                                context,
                                                'Salon deleted',
                                              );
                                            }
                                            await _load();
                                          } catch (e) {
                                            if (context.mounted) {
                                              AppSnackbar.showError(
                                                  context, e);
                                            }
                                          }
                                        },
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                    const Divider(height: 20),
                                    Row(
                                      children: [
                                        Text(
                                          'Branches (${branches.length})',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        const Spacer(),
                                        TextButton.icon(
                                          onPressed: () =>
                                              _openBranchForm(salon),
                                          icon: const Icon(Icons.add, size: 18),
                                          label: const Text('Add Branch'),
                                        ),
                                      ],
                                    ),
                                    ...branches.map(
                                      (b) => Container(
                                        margin: const EdgeInsets.only(top: 8),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHighest
                                              .withValues(alpha: 0.4),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    b.branchName,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                StatusPill(
                                                  label: b.isOpen
                                                      ? 'OPEN'
                                                      : 'CLOSED',
                                                  color: b.isOpen
                                                      ? AppColors.success
                                                      : AppColors.error,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${b.address ?? ''}, ${b.city ?? ''}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                FilterChip(
                                                  selected: b.isActive,
                                                  label: Text(
                                                    b.isActive
                                                        ? 'Active'
                                                        : 'Inactive',
                                                  ),
                                                  onSelected: (v) async {
                                                    try {
                                                      // Audit Finding #3: activating resets isOpen=false
                                                      await repo.setBranchStatus(
                                                          b.id, v);
                                                      await _load();
                                                      if (context.mounted &&
                                                          v) {
                                                        AppSnackbar.showInfo(
                                                          context,
                                                          'Branch active (open status reset to closed; toggle Open when ready).',
                                                        );
                                                      }
                                                    } catch (e) {
                                                      if (context.mounted) {
                                                        AppSnackbar.showError(
                                                            context, e);
                                                      }
                                                    }
                                                  },
                                                ),
                                                FilterChip(
                                                  selected: b.isOpen,
                                                  label: const Text('Open'),
                                                  onSelected: (approved &&
                                                          b.isActive)
                                                      ? (v) async {
                                                          try {
                                                            await repo
                                                                .setBranchLiveStatus(
                                                                    b.id, v);
                                                            await _load();
                                                          } catch (e) {
                                                            if (context
                                                                .mounted) {
                                                              AppSnackbar
                                                                  .showError(
                                                                      context,
                                                                      e);
                                                            }
                                                          }
                                                        }
                                                      : null,
                                                ),
                                                IconButton(
                                                  onPressed: () =>
                                                      _openBranchForm(salon, b),
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                    size: 18,
                                                  ),
                                                ),
                                                IconButton(
                                                  onPressed: () async {
                                                    try {
                                                      final msg = await repo
                                                          .deleteBranch(b.id);
                                                      if (context.mounted) {
                                                        AppSnackbar.showSuccess(
                                                            context, msg);
                                                      }
                                                      await _load();
                                                    } catch (e) {
                                                      if (context.mounted) {
                                                        AppSnackbar.showError(
                                                            context, e);
                                                      }
                                                    }
                                                  },
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                    size: 18,
                                                    color: AppColors.error,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                          },
                        ),
                      ),
                    ),
    );
  }
}
