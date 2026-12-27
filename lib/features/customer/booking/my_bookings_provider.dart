import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/data/repositories/booking_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';

class MyBookingsState {
  const MyBookingsState({
    this.bookings = const [],
    this.filterStatus,
    this.onlyActive = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasNext = false,
    this.page = 0,
    this.error,
  });

  final List<BookingModel> bookings;
  final BookingStatus? filterStatus;
  final bool onlyActive;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasNext;
  final int page;
  final Object? error;

  MyBookingsState copyWith({
    List<BookingModel>? bookings,
    BookingStatus? filterStatus,
    bool clearFilterStatus = false,
    bool? onlyActive,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasNext,
    int? page,
    Object? error,
    bool clearError = false,
  }) {
    return MyBookingsState(
      bookings: bookings ?? this.bookings,
      filterStatus:
          clearFilterStatus ? null : (filterStatus ?? this.filterStatus),
      onlyActive: onlyActive ?? this.onlyActive,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasNext: hasNext ?? this.hasNext,
      page: page ?? this.page,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class MyBookingsNotifier extends StateNotifier<MyBookingsState> {
  MyBookingsNotifier(this._repo, this._isAuth) : super(const MyBookingsState()) {
    if (_isAuth) {
      refresh();
    }
  }

  final BookingRepository _repo;
  final bool _isAuth;

  Future<void> refresh() async {
    if (!_isAuth) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      if (state.filterStatus != null) {
        final list = await _repo.getMyBookingsByStatus(state.filterStatus!);
        if (!mounted) return;
        state = state.copyWith(
          bookings: list,
          hasNext: false,
          page: 0,
          isLoading: false,
        );
      } else {
        final paged = await _repo.getMyBookingsPaged(page: 0);
        if (!mounted) return;
        final items = state.onlyActive
            ? paged.content.where((b) => b.status.isActive).toList()
            : paged.content;
        state = state.copyWith(
          bookings: items,
          hasNext: paged.hasNext,
          page: paged.page,
          isLoading: false,
        );
      }
    } catch (e) {
      if (mounted) state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    if (!_isAuth ||
        state.filterStatus != null ||
        state.isLoading ||
        state.isLoadingMore ||
        !state.hasNext) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    try {
      final paged = await _repo.getMyBookingsPaged(page: state.page + 1);
      if (!mounted) return;
      final incoming = state.onlyActive
          ? paged.content.where((b) => b.status.isActive).toList()
          : paged.content;
      state = state.copyWith(
        bookings: [...state.bookings, ...incoming],
        hasNext: paged.hasNext,
        page: paged.page,
        isLoadingMore: false,
      );
    } catch (e) {
      if (mounted) state = state.copyWith(isLoadingMore: false, error: e);
    }
  }

  void setFilter({BookingStatus? status, bool onlyActive = false}) {
    state = state.copyWith(
      filterStatus: status,
      clearFilterStatus: status == null,
      onlyActive: onlyActive,
    );
    refresh();
  }

  Future<BookingModel> checkIn(String bookingId) async {
    final updated = await _repo.checkInBooking(bookingId);
    _replaceBooking(updated);
    return updated;
  }

  Future<BookingModel> cancel(String bookingId, String reason) async {
    final updated = await _repo.cancelBooking(bookingId: bookingId, reason: reason);
    _replaceBooking(updated);
    return updated;
  }

  Future<BookingModel> reschedule({
    required String bookingId,
    required DateTime newStart,
    String? newBarberId,
    String? notes,
  }) async {
    final updated = await _repo.rescheduleBooking(
      bookingId: bookingId,
      newScheduledStartAt: newStart,
      newBarberProfileId: newBarberId,
      notes: notes,
    );
    _replaceBooking(updated);
    return updated;
  }

  void _replaceBooking(BookingModel updated) {
    final idx = state.bookings.indexWhere((b) => b.id == updated.id);
    if (idx != -1) {
      final copy = [...state.bookings];
      copy[idx] = updated;
      state = state.copyWith(bookings: copy);
    } else {
      refresh();
    }
  }
}

final myBookingsProvider =
    StateNotifierProvider<MyBookingsNotifier, MyBookingsState>((ref) {
  final auth = ref.watch(authProvider);
  final repo = ref.watch(bookingRepositoryProvider);
  return MyBookingsNotifier(
    repo,
    auth.isAuthenticated && auth.role == UserRole.customer,
  );
});
