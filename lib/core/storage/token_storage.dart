import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
    this.tokenType = 'Bearer',
  });

  final String userId;
  final String name;
  final String email;
  final UserRole role;
  final String accessToken;
  final String refreshToken;
  final String tokenType;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      userId: (json['userId'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: UserRole.fromApi(json['role']?.toString()),
      accessToken: (json['accessToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? '').toString(),
      tokenType: (json['tokenType'] ?? 'Bearer').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'name': name,
        'email': email,
        'role': role.apiValue,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'tokenType': tokenType,
      };
}

class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
            );

  static const _sessionKey = 'kurly_auth_session_v1';
  final FlutterSecureStorage _storage;

  AuthSession? _memoryCache;

  Future<AuthSession?> readSession() async {
    if (_memoryCache != null) return _memoryCache;
    try {
      final raw = await _storage.read(key: _sessionKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final session = AuthSession.fromJson(decoded);
        if (session.accessToken.isNotEmpty && session.refreshToken.isNotEmpty) {
          _memoryCache = session;
          return session;
        }
      }
    } catch (_) {
      await clearSession();
    }
    return null;
  }

  Future<void> saveSession(AuthSession session) async {
    _memoryCache = session;
    await _storage.write(
      key: _sessionKey,
      value: jsonEncode(session.toJson()),
    );
  }

  Future<void> clearSession() async {
    _memoryCache = null;
    try {
      await _storage.delete(key: _sessionKey);
    } catch (_) {
      // Ignore keystore reset edge cases
    }
  }
}

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
