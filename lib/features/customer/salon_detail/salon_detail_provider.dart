import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/data/repositories/public_repository.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/payment_review_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/service_models.dart';

class SalonDetailState {
  const SalonDetailState({
    this.salon,
    this.branches = const [],
    this.selectedBranchId,
    this.services = const [],
    this.barbers = const [],
    this.queue,
    this.salonReviews = const [],
    this.branchReviews = const [],
    this.isLoading = true,
    this.isBranchLoading = false,
    this.error,
  });

  final SalonModel? salon;
  final List<BranchModel> branches;
  final String? selectedBranchId;
  final List<PublicBranchServiceModel> services;
  final List<BarberModel> barbers;
  final PublicBranchQueueResponse? queue;
  final List<ReviewModel> salonReviews;
  final List<ReviewModel> branchReviews;
  final bool isLoading;
  final bool isBranchLoading;
  final Object? error;

  BranchModel? get selectedBranch {
    if (branches.isEmpty) return null;
    if (selectedBranchId == null) return branches.first;
    return branches.firstWhere(
      (b) => b.id == selectedBranchId,
      orElse: () => branches.first,
    );
  }

  SalonDetailState copyWith({
    SalonModel? salon,
    List<BranchModel>? branches,
    String? selectedBranchId,
    List<PublicBranchServiceModel>? services,
    List<BarberModel>? barbers,
    PublicBranchQueueResponse? queue,
    bool clearQueue = false,
    List<ReviewModel>? salonReviews,
    List<ReviewModel>? branchReviews,
    bool? isLoading,
    bool? isBranchLoading,
    Object? error,
    bool clearError = false,
  }) {
    return SalonDetailState(
      salon: salon ?? this.salon,
      branches: branches ?? this.branches,
      selectedBranchId: selectedBranchId ?? this.selectedBranchId,
      services: services ?? this.services,
      barbers: barbers ?? this.barbers,
      queue: clearQueue ? null : (queue ?? this.queue),
      salonReviews: salonReviews ?? this.salonReviews,
      branchReviews: branchReviews ?? this.branchReviews,
      isLoading: isLoading ?? this.isLoading,
      isBranchLoading: isBranchLoading ?? this.isBranchLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SalonDetailNotifier extends StateNotifier<SalonDetailState> {
  SalonDetailNotifier(
    this._repo,
    this._salonId, {
    SalonModel? initialSalon,
  }) : super(SalonDetailState(salon: initialSalon)) {
    load();
  }

  final PublicRepository _repo;
  final String _salonId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final branchesFuture = _repo.getSalonBranches(_salonId);
      final reviewsFuture = _repo.getSalonReviews(_salonId);
      final salonFuture = state.salon != null
          ? Future.value(state.salon)
          : _repo.getPublicSalons().then(
                (list) => list.firstWhere(
                  (s) => s.id == _salonId,
                  orElse: () => SalonModel(id: _salonId, name: 'Salon'),
                ),
              );

      final branches = await branchesFuture;
      final reviews = await reviewsFuture;
      final salon = await salonFuture;
      if (!mounted) return;

      final branchId =
          branches.isNotEmpty ? (state.selectedBranchId ?? branches.first.id) : null;

      state = state.copyWith(
        salon: salon,
        branches: branches,
        selectedBranchId: branchId,
        salonReviews: reviews,
        isLoading: false,
      );

      if (branchId != null) {
        await _loadBranchData(branchId);
      }
    } catch (e) {
      if (mounted) state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> selectBranch(String branchId) async {
    if (state.selectedBranchId == branchId) return;
    state = state.copyWith(selectedBranchId: branchId);
    await _loadBranchData(branchId);
  }

  Future<void> refreshBranchData() async {
    final id = state.selectedBranchId;
    if (id != null) await _loadBranchData(id);
  }

  Future<void> _loadBranchData(String branchId) async {
    state = state.copyWith(isBranchLoading: true);
    try {
      final results = await Future.wait([
        _repo.getBranchServices(branchId),
        _repo.getBranchBarbers(branchId),
        _repo.getBranchQueue(branchId),
        _repo.getBranchReviews(branchId),
      ]);
      if (!mounted) return;
      state = state.copyWith(
        services: results[0] as List<PublicBranchServiceModel>,
        barbers: results[1] as List<BarberModel>,
        queue: results[2] as PublicBranchQueueResponse,
        branchReviews: results[3] as List<ReviewModel>,
        isBranchLoading: false,
      );
    } catch (e) {
      if (mounted) {
        state = state.copyWith(isBranchLoading: false, error: e);
      }
    }
  }
}

final salonDetailProvider = StateNotifierProvider.autoDispose
    .family<SalonDetailNotifier, SalonDetailState, ({String id, SalonModel? salon})>(
  (ref, arg) {
    return SalonDetailNotifier(
      ref.watch(publicRepositoryProvider),
      arg.id,
      initialSalon: arg.salon,
    );
  },
);
