import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/storage/token_storage.dart';

/// Broadcast callback when single-flight refresh fails or token is revoked.
final sessionExpiredSignalProvider =
    StateProvider<int>((ref) => 0);

class ApiClient {
  ApiClient({
    required String baseUrl,
    required this._tokenStorage,
    required this._onSessionExpired,
  }) {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        sendTimeout: AppConstants.sendTimeout,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _refreshDio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        sendTimeout: AppConstants.sendTimeout,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(_AuthAndErrorInterceptor(this));
  }

  late final Dio _dio;
  late final Dio _refreshDio;
  final TokenStorage _tokenStorage;
  final VoidCallback _onSessionExpired;

  Completer<AuthSession?>? _refreshCompleter;

  Dio get dio => _dio;

  @visibleForTesting
  Dio get refreshDio => _refreshDio;

  void updateBaseUrl(String baseUrl) {
    _dio.options.baseUrl = baseUrl;
    _refreshDio.options.baseUrl = baseUrl;
  }

  /// Single-flight mutex token rotation (`POST /api/auth/refresh`).
  /// Ensures concurrent 401 responses share one refresh call so the backend's
  /// single-use refresh token reuse detection is never triggered accidentally.
  Future<AuthSession?> refreshSessionSingleFlight() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<AuthSession?>();
    _refreshCompleter = completer;

    try {
      final current = await _tokenStorage.readSession();
      if (current == null || current.refreshToken.isEmpty) {
        await _tokenStorage.clearSession();
        _onSessionExpired();
        completer.complete(null);
        return null;
      }

      final response = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refreshToken': current.refreshToken},
      );

      final data = response.data;
      if (data == null) {
        throw const ApiException(
          message: 'Empty refresh response',
          statusCode: 401,
        );
      }

      final rotated = AuthSession.fromJson(data);
      await _tokenStorage.saveSession(rotated);
      completer.complete(rotated);
      return rotated;
    } catch (_) {
      await _tokenStorage.clearSession();
      _onSessionExpired();
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}

class _AuthAndErrorInterceptor extends QueuedInterceptor {
  _AuthAndErrorInterceptor(this._client);

  final ApiClient _client;

  static const _unauthenticatedAuthPaths = {
    ApiEndpoints.login,
    ApiEndpoints.register,
    ApiEndpoints.registerSalonOwner,
    ApiEndpoints.refresh,
    ApiEndpoints.forgotPassword,
    ApiEndpoints.resetPassword,
  };

  bool _shouldAttachBearer(String path) {
    if (_unauthenticatedAuthPaths.contains(path)) return false;
    if (path == ApiEndpoints.health || path.startsWith('/actuator/')) {
      return false;
    }
    return true;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_shouldAttachBearer(options.path)) {
      final session = await _client._tokenStorage.readSession();
      if (session != null && session.accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer ${session.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final options = err.requestOptions;
    final alreadyRetried = options.extra['_authRetried'] == true;

    if (status == 401 &&
        !alreadyRetried &&
        _shouldAttachBearer(options.path) &&
        !options.path.startsWith('/api/public/') &&
        options.path != ApiEndpoints.logout) {
      final sentAuth = options.headers['Authorization']?.toString();
      final latestStored = await _client._tokenStorage.readSession();
      AuthSession? refreshed;
      if (latestStored != null &&
          latestStored.accessToken.isNotEmpty &&
          sentAuth != null &&
          sentAuth != 'Bearer ${latestStored.accessToken}') {
        // Another request already rotated the token while this one was queued.
        refreshed = latestStored;
      } else {
        refreshed = await _client.refreshSessionSingleFlight();
      }
      if (refreshed != null) {
        try {
          options.extra['_authRetried'] = true;
          options.headers['Authorization'] = 'Bearer ${refreshed.accessToken}';
          final retryResponse = await _client.dio.fetch<dynamic>(options);
          return handler.resolve(retryResponse);
        } on DioException catch (retryErr) {
          return handler.reject(
            DioException(
              requestOptions: retryErr.requestOptions,
              response: retryErr.response,
              type: retryErr.type,
              error: ApiException.fromDioException(retryErr),
            ),
          );
        }
      }
    }

    final parsed = ApiException.fromDioException(err);
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: parsed,
      ),
    );
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  final initialUrl = ref.read(appConfigProvider).baseUrl;

  final client = ApiClient(
    baseUrl: initialUrl,
    tokenStorage: tokenStorage,
    onSessionExpired: () {
      ref.read(sessionExpiredSignalProvider.notifier).state++;
    },
  );

  ref.listen<AppConfigState>(appConfigProvider, (_, next) {
    client.updateBaseUrl(next.baseUrl);
  });

  return client;
});
