import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/data/repositories/notification_repository.dart';
import 'package:kurly_saloon/domain/models/notification_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';

class UnreadCountNotifier extends StateNotifier<int> {
  UnreadCountNotifier(this._repo, this._isAuthenticated) : super(0) {
    if (_isAuthenticated) {
      refresh();
      _timer = Timer.periodic(
        AppConstants.notificationPollingInterval,
        (_) => refresh(),
      );
    }
  }

  final NotificationRepository _repo;
  final bool _isAuthenticated;
  Timer? _timer;

  Future<void> refresh() async {
    if (!_isAuthenticated) return;
    try {
      final count = await _repo.getUnreadCount();
      if (mounted) state = count;
    } catch (_) {
      // Keep polling quiet on transient background errors
    }
  }

  void decrement() {
    if (state > 0) state = state - 1;
  }

  void clear() {
    state = 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final unreadCountProvider =
    StateNotifierProvider<UnreadCountNotifier, int>((ref) {
  final auth = ref.watch(authProvider);
  final repo = ref.watch(notificationRepositoryProvider);
  return UnreadCountNotifier(repo, auth.isAuthenticated);
});

class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.isLoading = false,
    this.hasNext = false,
    this.page = 0,
    this.error,
  });

  final List<NotificationModel> items;
  final bool isLoading;
  final bool hasNext;
  final int page;
  final Object? error;

  NotificationsState copyWith({
    List<NotificationModel>? items,
    bool? isLoading,
    bool? hasNext,
    int? page,
    Object? error,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      hasNext: hasNext ?? this.hasNext,
      page: page ?? this.page,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier(this._repo, this._ref)
      : super(const NotificationsState()) {
    loadInitial();
  }

  final NotificationRepository _repo;
  final Ref _ref;

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final paged = await _repo.getPaged(page: 0);
      state = NotificationsState(
        items: paged.content,
        hasNext: paged.hasNext,
        page: paged.page,
      );
      await _ref.read(unreadCountProvider.notifier).refresh();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasNext) return;
    state = state.copyWith(isLoading: true);
    try {
      final paged = await _repo.getPaged(page: state.page + 1);
      state = state.copyWith(
        items: [...state.items, ...paged.content],
        hasNext: paged.hasNext,
        page: paged.page,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> markRead(String id) async {
    final idx = state.items.indexWhere((n) => n.id == id);
    if (idx != -1 && state.items[idx].isRead) return;
    try {
      final updated = await _repo.markRead(id);
      final next = [...state.items];
      if (idx != -1) next[idx] = updated;
      state = state.copyWith(items: next);
      _ref.read(unreadCountProvider.notifier).decrement();
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    await _repo.markAllRead();
    state = state.copyWith(
      items: state.items.map((n) => n.copyWith(isRead: true)).toList(),
    );
    _ref.read(unreadCountProvider.notifier).clear();
  }
}

final notificationsProvider = StateNotifierProvider.autoDispose<
    NotificationsNotifier, NotificationsState>((ref) {
  return NotificationsNotifier(
    ref.watch(notificationRepositoryProvider),
    ref,
  );
});
