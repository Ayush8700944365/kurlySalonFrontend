import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/data/repositories/customer_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/customer_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';

class CustomerProfileState {
  const CustomerProfileState({
    this.profile,
    this.isIncomplete = false,
    this.isLoading = false,
    this.error,
  });

  final CustomerProfileModel? profile;
  final bool isIncomplete;
  final bool isLoading;
  final Object? error;

  CustomerProfileState copyWith({
    CustomerProfileModel? profile,
    bool? isIncomplete,
    bool? isLoading,
    Object? error,
    bool clearError = false,
  }) {
    return CustomerProfileState(
      profile: profile ?? this.profile,
      isIncomplete: isIncomplete ?? this.isIncomplete,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CustomerProfileNotifier extends StateNotifier<CustomerProfileState> {
  CustomerProfileNotifier(this._repo, this._isCustomer)
      : super(const CustomerProfileState()) {
    if (_isCustomer) {
      load();
    }
  }

  final CustomerRepository _repo;
  final bool _isCustomer;

  Future<void> load() async {
    if (!_isCustomer) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repo.getProfile();
      if (!mounted) return;
      state = CustomerProfileState(
        profile: profile,
        isIncomplete: profile == null,
      );
    } catch (e) {
      if (mounted) state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<CustomerProfileModel> save(CustomerProfileModel draft) async {
    final saved = await _repo.upsertProfile(draft);
    state = CustomerProfileState(
      profile: saved,
      isIncomplete: false,
    );
    return saved;
  }
}

final customerProfileProvider =
    StateNotifierProvider<CustomerProfileNotifier, CustomerProfileState>((ref) {
  final auth = ref.watch(authProvider);
  final repo = ref.watch(customerRepositoryProvider);
  return CustomerProfileNotifier(
    repo,
    auth.isAuthenticated && auth.role == UserRole.customer,
  );
});
