import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/owner_catalog_barber_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/service_models.dart';

class OwnerCatalogScreen extends ConsumerStatefulWidget {
  const OwnerCatalogScreen({super.key});

  @override
  ConsumerState<OwnerCatalogScreen> createState() => _OwnerCatalogScreenState();
}

class _OwnerCatalogScreenState extends ConsumerState<OwnerCatalogScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<SalonModel> _salons = [];
  List<BranchModel> _branches = [];
  String? _salonId;
  String? _branchId;

  List<SalonServiceModel> _masterServices = [];
  List<PublicBranchServiceModel> _branchOfferings = [];
  List<BarberModel> _barbers = [];
  Map<String, BarberModel> _branchAssignedByBarber = {};
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    Future.microtask(_loadInitial);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final salonRepo = ref.read(ownerSalonRepositoryProvider);
      final salons = await salonRepo.getMySalons();
      if (!mounted) return;
      _salons = salons;
      _salonId ??= salons.isNotEmpty ? salons.first.id : null;
      await _loadSalonCatalog();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _loadSalonCatalog() async {
    if (_salonId == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final salonRepo = ref.read(ownerSalonRepositoryProvider);
      final catRepo = ref.read(ownerCatalogBarberRepositoryProvider);

      final branches = await salonRepo.getBranchesBySalon(_salonId!);
      _branches = branches;
      if (_branchId == null || !branches.any((b) => b.id == _branchId)) {
        _branchId = branches.isNotEmpty ? branches.first.id : null;
      }

      final services = await catRepo.getMasterServices(_salonId!);
      final barbers = await catRepo.getSalonBarbers(_salonId!);
      final offerings = _branchId != null
          ? await catRepo.getBranchOfferings(_branchId!)
          : <PublicBranchServiceModel>[];
      final branchBarbers = _branchId != null
          ? await catRepo
              .getBranchBarbers(_branchId!)
              .catchError((_) => <BarberModel>[])
          : <BarberModel>[];
      final assignedMap = <String, BarberModel>{
        for (final bb in branchBarbers) bb.barberProfileId: bb,
      };

      if (!mounted) return;
      setState(() {
        _masterServices = services;
        _barbers = barbers;
        _branchOfferings = offerings;
        _branchAssignedByBarber = assignedMap;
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

  Future<void> _openServiceForm([SalonServiceModel? existing]) async {
    if (_salonId == null) return;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.serviceName ?? '');
    final catCtrl =
        TextEditingController(text: existing?.category ?? 'Haircut');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing?.defaultPrice.toStringAsFixed(0) ?? '350',
    );
    final durCtrl = TextEditingController(
      text: '${existing?.defaultDurationMinutes ?? 30}',
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'New Master Service' : 'Edit Service'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  validator: (v) =>
                      Validators.requiredText(v, 'Service name', max: 100),
                  decoration: const InputDecoration(labelText: 'Service Name'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: catCtrl,
                  validator: (v) =>
                      Validators.requiredText(v, 'Category', max: 50),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: descCtrl,
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.positiveNumber(v, 'Price'),
                  decoration:
                      const InputDecoration(labelText: 'Default Price (₹)'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: durCtrl,
                  keyboardType: TextInputType.number,
                  validator: Validators.durationMinutes,
                  decoration:
                      const InputDecoration(labelText: 'Duration (5–480 min)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final repo = ref.read(ownerCatalogBarberRepositoryProvider);
                if (existing == null) {
                  await repo.createMasterService(
                    _salonId!,
                    serviceName: nameCtrl.text,
                    category: catCtrl.text,
                    description: descCtrl.text,
                    defaultPrice: double.parse(priceCtrl.text.trim()),
                    defaultDurationMinutes: int.parse(durCtrl.text.trim()),
                  );
                } else {
                  await repo.updateMasterService(
                    existing.id,
                    serviceName: nameCtrl.text,
                    category: catCtrl.text,
                    description: descCtrl.text,
                    defaultPrice: double.parse(priceCtrl.text.trim()),
                    defaultDurationMinutes: int.parse(durCtrl.text.trim()),
                  );
                }
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  AppSnackbar.showSuccess(ctx, 'Service saved!');
                }
                await _loadSalonCatalog();
              } catch (e) {
                if (ctx.mounted) AppSnackbar.showError(ctx, e);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    catCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
    durCtrl.dispose();
  }

  Future<void> _openBarberForm() async {
    if (_salonId == null) return;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final expCtrl = TextEditingController(text: '3');
    final specsCtrl = TextEditingController(text: 'Fade, Beard');
    final bioCtrl = TextEditingController();
    final selectedServiceIds = <String>{};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final inset = MediaQuery.viewInsetsOf(ctx).bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Onboard New Barber',
                      style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    validator: (v) =>
                        Validators.requiredText(v, 'Name', min: 2, max: 50),
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                    decoration: const InputDecoration(labelText: 'Login Email'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    validator: Validators.tenDigitPhone,
                    decoration: const InputDecoration(
                      labelText: 'Phone (10 digits)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passCtrl,
                    obscureText: true,
                    validator: (v) => Validators.password(v, min: 8, max: 72),
                    decoration: const InputDecoration(
                      labelText: 'Login Password (8–72 chars)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: expCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Experience (years)'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: specsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Specializations (comma-separated)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bioCtrl,
                    maxLength: 500,
                    decoration:
                        const InputDecoration(labelText: 'Bio (optional)'),
                  ),
                  if (_masterServices.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Capable Services',
                        style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _masterServices.map((s) {
                        final sel = selectedServiceIds.contains(s.id);
                        return FilterChip(
                          selected: sel,
                          label: Text(s.serviceName),
                          onSelected: (v) => setModalState(() {
                            if (v) {
                              selectedServiceIds.add(s.id);
                            } else {
                              selectedServiceIds.remove(s.id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      try {
                        final specs = specsCtrl.text
                            .split(',')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList();
                        await ref
                            .read(ownerCatalogBarberRepositoryProvider)
                            .createBarber(
                              _salonId!,
                              name: nameCtrl.text,
                              email: emailCtrl.text,
                              phone: phoneCtrl.text,
                              password: passCtrl.text,
                              experienceYears:
                                  int.tryParse(expCtrl.text.trim()) ?? 0,
                              specializations: specs,
                              serviceIds: selectedServiceIds.toList(),
                              bio: bioCtrl.text,
                            );
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          AppSnackbar.showSuccess(ctx, 'Barber onboarded!');
                        }
                        await _loadSalonCatalog();
                      } catch (e) {
                        if (ctx.mounted) AppSnackbar.showError(ctx, e);
                      }
                    },
                    child: const Text('Create Barber Account'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    passCtrl.dispose();
    expCtrl.dispose();
    specsCtrl.dispose();
    bioCtrl.dispose();
  }

  Future<void> _openEditOfferingDialog(PublicBranchServiceModel o) async {
    final formKey = GlobalKey<FormState>();
    final priceCtrl = TextEditingController(text: o.price.toStringAsFixed(0));
    final durCtrl = TextEditingController(text: '${o.durationMinutes}');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${o.serviceName}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => Validators.positiveNumber(v, 'Price'),
                decoration:
                    const InputDecoration(labelText: 'Branch Price (INR)'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: durCtrl,
                keyboardType: TextInputType.number,
                validator: Validators.durationMinutes,
                decoration: const InputDecoration(
                  labelText: 'Duration (5-480 min)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await ref
                    .read(ownerCatalogBarberRepositoryProvider)
                    .updateBranchOffering(
                      o.offeringId,
                      price: double.parse(priceCtrl.text.trim()),
                      durationMinutes: int.parse(durCtrl.text.trim()),
                    );
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  AppSnackbar.showSuccess(ctx, 'Branch offering updated!');
                }
                await _loadSalonCatalog();
              } catch (e) {
                if (ctx.mounted) AppSnackbar.showError(ctx, e);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    priceCtrl.dispose();
    durCtrl.dispose();
  }

  Future<void> _openEditBarberSheet(BarberModel barber) async {
    final formKey = GlobalKey<FormState>();
    final expCtrl = TextEditingController(text: '${barber.experienceYears}');
    final specsCtrl =
        TextEditingController(text: barber.specializations.join(', '));
    final bioCtrl = TextEditingController(text: barber.bio ?? '');
    final selectedServiceIds = barber.serviceIds.toSet();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final inset = MediaQuery.viewInsetsOf(ctx).bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Edit ${barber.name}',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: expCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Experience (years)'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: specsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Specializations (comma-separated)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bioCtrl,
                    maxLength: 500,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Bio (optional)'),
                  ),
                  if (_masterServices.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Capable Services',
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _masterServices.map((s) {
                        final sel = selectedServiceIds.contains(s.id);
                        return FilterChip(
                          selected: sel,
                          label: Text(s.serviceName),
                          onSelected: (v) => setModalState(() {
                            if (v) {
                              selectedServiceIds.add(s.id);
                            } else {
                              selectedServiceIds.remove(s.id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;
                            try {
                              final specs = specsCtrl.text
                                  .split(',')
                                  .map((e) => e.trim())
                                  .where((e) => e.isNotEmpty)
                                  .toList();
                              await ref
                                  .read(ownerCatalogBarberRepositoryProvider)
                                  .updateBarber(
                                    barber.barberProfileId,
                                    experienceYears:
                                        int.tryParse(expCtrl.text.trim()) ?? 0,
                                    specializations: specs,
                                    serviceIds: selectedServiceIds.toList(),
                                    bio: bioCtrl.text,
                                  );
                              if (ctx.mounted) {
                                Navigator.of(ctx).pop();
                                AppSnackbar.showSuccess(
                                  ctx,
                                  'Barber profile updated!',
                                );
                              }
                              await _loadSalonCatalog();
                            } catch (e) {
                              if (ctx.mounted) AppSnackbar.showError(ctx, e);
                            }
                          },
                          child: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    expCtrl.dispose();
    specsCtrl.dispose();
    bioCtrl.dispose();
  }

  Future<void> _openWeeklyScheduleEditor(BarberModel barber) async {
    if (_branchId == null) {
      AppSnackbar.showInfo(context, 'Select a branch first.');
      return;
    }
    const weekDays = [
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
      'SUNDAY',
    ];
    final openCtrl = TextEditingController(text: '09:00:00');
    final closeCtrl = TextEditingController(text: '21:00:00');
    final breakStartCtrl = TextEditingController(text: '13:30:00');
    final breakEndCtrl = TextEditingController(text: '14:15:00');
    final activeDays = <String>{
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
    };
    bool hasExisting = false;

    try {
      final existing = await ref
          .read(ownerCatalogBarberRepositoryProvider)
          .getBarberAvailability(barber.barberProfileId);
      final match = existing.where((a) => a.branchId == _branchId).toList();
      if (match.isNotEmpty && match.first.daySchedules.isNotEmpty) {
        hasExisting = true;
        activeDays
          ..clear()
          ..addAll(match.first.daySchedules.map((d) => d.dayOfWeek));
        openCtrl.text = match.first.daySchedules.first.openingTime;
        closeCtrl.text = match.first.daySchedules.first.closingTime;
      }
    } catch (_) {}

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('${barber.name} • Weekly Schedule'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: weekDays.map((d) {
                    final sel = activeDays.contains(d);
                    return FilterChip(
                      selected: sel,
                      label: Text(d.substring(0, 3)),
                      onSelected: (v) => setDlgState(() {
                        if (v) {
                          activeDays.add(d);
                        } else {
                          activeDays.remove(d);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: openCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Shift Start (HH:mm:ss)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: closeCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Shift End (HH:mm:ss)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: breakStartCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Break Start (HH:mm:ss)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: breakEndCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Break End (HH:mm:ss)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final schedules = activeDays
                    .map(
                      (day) => DayScheduleModel(
                        dayOfWeek: day,
                        openingTime: openCtrl.text.trim(),
                        closingTime: closeCtrl.text.trim(),
                        breakSlots: [
                          BreakSlotModel(
                            startTime: breakStartCtrl.text.trim(),
                            endTime: breakEndCtrl.text.trim(),
                          ),
                        ],
                      ),
                    )
                    .toList();
                try {
                  await ref
                      .read(ownerCatalogBarberRepositoryProvider)
                      .upsertAvailability(
                        barberProfileId: barber.barberProfileId,
                        branchId: _branchId!,
                        daySchedules: schedules,
                        isUpdate: hasExisting,
                      );
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    AppSnackbar.showSuccess(ctx, 'Schedule saved!');
                  }
                } catch (e) {
                  if (ctx.mounted) AppSnackbar.showError(ctx, e);
                }
              },
              child: const Text('Save Schedule'),
            ),
          ],
        ),
      ),
    );
    openCtrl.dispose();
    closeCtrl.dispose();
    breakStartCtrl.dispose();
    breakEndCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catRepo = ref.read(ownerCatalogBarberRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalog & Staff'),
        actions: const [NotificationBellButton()],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Master Services'),
            Tab(text: 'Branch Menu'),
            Tab(text: 'Barbers'),
          ],
        ),
      ),
      body: _salons.isEmpty && !_loading
          ? EmptyStateView(
              icon: Icons.design_services_outlined,
              title: 'Create a Salon First',
              subtitle:
                  'Register your salon in the Salons tab to configure services and stylists.',
              actionLabel: 'Refresh',
              onAction: _loadInitial,
            )
          : Column(
              children: [
                if (_salons.isNotEmpty)
                  ResponsiveContainer(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _salonId,
                            isExpanded: true,
                            decoration:
                                const InputDecoration(labelText: 'Salon'),
                            items: _salons
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s.id,
                                    child: Text(
                                      s.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _salonId = v);
                                _loadSalonCatalog();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (_branches.isNotEmpty)
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _branchId,
                              isExpanded: true,
                              decoration:
                                  const InputDecoration(labelText: 'Branch'),
                              items: _branches
                                  .map(
                                    (b) => DropdownMenuItem(
                                      value: b.id,
                                      child: Text(
                                        b.branchName,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _branchId = v);
                                  _loadSalonCatalog();
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _loading
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: ShimmerListPlaceholder(count: 4, height: 110),
                        )
                      : _error != null
                          ? ErrorStateView(
                              error: _error!,
                              onRetry: _loadSalonCatalog,
                            )
                          : TabBarView(
                              controller: _tabs,
                              children: [
                                _buildMasterServicesTab(catRepo),
                                _buildBranchMenuTab(catRepo),
                                _buildBarbersTab(catRepo),
                              ],
                            ),
                ),
              ],
            ),
    );
  }

  Widget _buildMasterServicesTab(OwnerCatalogBarberRepository repo) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openServiceForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Service'),
      ),
      body: _masterServices.isEmpty
          ? EmptyStateView(
              icon: Icons.cut_outlined,
              title: 'No Master Services',
              subtitle: 'Add services to assign across your branches.',
              actionLabel: 'Add Service',
              onAction: () => _openServiceForm(),
            )
          : ResponsiveContainer(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
                itemCount: _masterServices.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final s = _masterServices[i];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.serviceName,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              Text(
                                CurrencyUtils.formatInr(s.defaultPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          Text('${s.category} • ${s.defaultDurationMinutes} min'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (_branchId != null)
                                FilledButton.tonal(
                                  onPressed: () async {
                                    try {
                                      await repo.assignServiceToBranch(
                                        branchId: _branchId!,
                                        serviceId: s.id,
                                        price: s.defaultPrice,
                                        durationMinutes:
                                            s.defaultDurationMinutes,
                                      );
                                      if (mounted) {
                                        AppSnackbar.showSuccess(
                                          context,
                                          'Assigned to branch!',
                                        );
                                      }
                                      await _loadSalonCatalog();
                                    } catch (e) {
                                      if (mounted) {
                                        AppSnackbar.showError(context, e);
                                      }
                                    }
                                  },
                                  child: const Text('Assign to Branch'),
                                ),
                              OutlinedButton(
                                onPressed: () => _openServiceForm(s),
                                child: const Text('Edit'),
                              ),
                              IconButton(
                                onPressed: () async {
                                  try {
                                    await repo.deleteMasterService(s.id);
                                    await _loadSalonCatalog();
                                  } catch (e) {
                                    if (mounted) {
                                      AppSnackbar.showError(context, e);
                                    }
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildBranchMenuTab(OwnerCatalogBarberRepository repo) {
    if (_branchOfferings.isEmpty) {
      return const EmptyStateView(
        icon: Icons.menu_book_outlined,
        title: 'No Branch Offerings',
        subtitle:
            'Assign services from Master Services to populate this branch menu.',
      );
    }
    return ResponsiveContainer(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
        itemCount: _branchOfferings.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final o = _branchOfferings[i];
          return Card(
            child: ListTile(
              title: Text(o.serviceName),
              subtitle: Text(
                '${CurrencyUtils.formatInr(o.price)} • ${o.durationMinutes} min',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit Price & Duration',
                    onPressed: () => _openEditOfferingDialog(o),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  Switch(
                    value: o.isAvailable,
                    onChanged: (v) async {
                      try {
                        await repo.setBranchOfferingAvailability(
                            o.offeringId, v);
                        await _loadSalonCatalog();
                      } catch (e) {
                        if (mounted) AppSnackbar.showError(context, e);
                      }
                    },
                  ),
                  IconButton(
                    onPressed: () async {
                      try {
                        await repo.deleteBranchOffering(o.offeringId);
                        await _loadSalonCatalog();
                      } catch (e) {
                        if (mounted) AppSnackbar.showError(context, e);
                      }
                    },
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.error),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBarbersTab(OwnerCatalogBarberRepository repo) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openBarberForm,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add Barber'),
      ),
      body: _barbers.isEmpty
          ? EmptyStateView(
              icon: Icons.people_outline_rounded,
              title: 'No Barbers Yet',
              subtitle:
                  'Onboard barbers and assign them to branches and schedules.',
              actionLabel: 'Add Barber',
              onAction: _openBarberForm,
            )
          : ResponsiveContainer(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
                itemCount: _barbers.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final b = _barbers[i];
                  final assigned = _branchAssignedByBarber[b.barberProfileId];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  b.name,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              StatusPill(
                                label: b.liveStatus.label,
                                color: barberLiveStatusColor(b.liveStatus),
                              ),
                            ],
                          ),
                          Text(
                            '${b.experienceYears} yrs • ${b.specializations.join(', ')}',
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (_branchId != null)
                                FilledButton.tonal(
                                  onPressed: () async {
                                    try {
                                      await repo.assignBarberToBranch(
                                        barberProfileId: b.barberProfileId,
                                        branchId: _branchId!,
                                      );
                                      if (mounted) {
                                        AppSnackbar.showSuccess(
                                          context,
                                          'Barber assigned to branch!',
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        AppSnackbar.showError(context, e);
                                      }
                                    }
                                  },
                                  child: const Text('Assign Branch'),
                                ),
                              OutlinedButton.icon(
                                onPressed: () => _openEditBarberSheet(b),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text('Edit'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _openWeeklyScheduleEditor(b),
                                icon: const Icon(Icons.schedule_rounded, size: 16),
                                label: const Text('Schedule'),
                              ),
                              if (assigned?.assignmentId != null &&
                                  assigned!.assignmentId!.isNotEmpty)
                                FilterChip(
                                  selected: assigned.active,
                                  label: Text(
                                    assigned.active
                                        ? 'Branch Assigned'
                                        : 'Assignment Paused',
                                  ),
                                  onSelected: (v) async {
                                    try {
                                      await repo.setAssignmentStatus(
                                        assigned.assignmentId!,
                                        v,
                                      );
                                      await _loadSalonCatalog();
                                    } catch (e) {
                                      if (mounted) {
                                        AppSnackbar.showError(context, e);
                                      }
                                    }
                                  },
                                ),
                              FilterChip(
                                selected: b.active,
                                label: Text(b.active ? 'Active' : 'Inactive'),
                                onSelected: (v) async {
                                  try {
                                    await repo.setBarberStatus(
                                      b.barberProfileId,
                                      v,
                                    );
                                    await _loadSalonCatalog();
                                  } catch (e) {
                                    if (mounted) {
                                      AppSnackbar.showError(context, e);
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
