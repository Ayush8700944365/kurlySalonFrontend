import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/storage/token_storage.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/auth_models.dart';

enum AuthStatus { initializing, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.initializing,
    this.session,
    this.profile,
    this.guestMode = false,
  });

  final AuthStatus status;
  final AuthSession? session;
  final UserProfileResponse? profile;
  final bool guestMode;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && session != null;

  UserRole? get role => session?.role;

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    UserProfileResponse? profile,
    bool? guestMode,
    bool clearSession = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      profile: clearSession ? null : (profile ?? this.profile),
      guestMode: guestMode ?? this.guestMode,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repo, this._storage, this._flavor)
      : super(const AuthState()) {
    restoreSession();
  }

  final AuthRepository _repo;
  final TokenStorage _storage;
  final AppFlavor _flavor;

  Future<void> restoreSession() async {
    final stored = await _storage.readSession();
    if (!mounted) return;
    if (stored == null || !_flavor.allowsRole(stored.role)) {
      if (stored != null) {
        await _storage.clearSession();
      }
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    state = AuthState(
      status: AuthStatus.authenticated,
      session: stored,
    );
    // Refresh profile silently in background to verify tokenVersion validity
    try {
      final me = await _repo.getMe();
      if (!mounted) return;
      state = state.copyWith(profile: me);
    } catch (_) {
      // Single-flight interceptor handles 401 refresh & sessionExpiredSignal if revoked
    }
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final session = await _repo.login(email: email, password: password);
    if (!_flavor.allowsRole(session.role)) {
      throw ApiException(
        message: _flavor.wrongAppMessage(session.role),
        statusCode: 403,
      );
    }
    await _storage.saveSession(session);
    state = AuthState(
      status: AuthStatus.authenticated,
      session: session,
      guestMode: false,
    );
    return session;
  }

  void enterGuestMode() {
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      guestMode: true,
    );
  }

  Future<void> logout() async {
    final refreshToken = state.session?.refreshToken;
    try {
      if (state.isAuthenticated) {
        await _repo.logout(refreshToken: refreshToken);
      }
    } catch (_) {
      // Always clear local session even if server is unreachable
    }
    await forceClearLocal();
  }

  Future<void> forceClearLocal() async {
    await _storage.clearSession();
    if (mounted) {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        guestMode: false,
      );
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final storage = ref.watch(tokenStorageProvider);
  final flavor = ref.watch(appFlavorProvider);
  final notifier = AuthNotifier(repo, storage, flavor);

  ref.listen<int>(sessionExpiredSignalProvider, (prev, next) {
    if (prev != null && next != prev) {
      notifier.forceClearLocal();
    }
  });

  return notifier;
});
