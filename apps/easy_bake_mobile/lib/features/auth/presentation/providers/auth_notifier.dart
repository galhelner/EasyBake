import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/auth_api_service.dart';
import '../../data/services/auth_storage_service.dart';
import '../../domain/models/auth_state.dart';

class AuthNotifier extends Notifier<AuthState> {
  Future<String?>? _refreshInFlight;

  @override
  AuthState build() => const AuthState();

  void setAuth({
    required String accessToken,
    String? refreshToken,
    bool? rememberMe,
    String? userId,
    String? email,
    String? fullName,
    String? displayName,
  }) {
    final effectiveRememberMe = rememberMe ?? state.rememberMe;
    final effectiveRefreshToken = effectiveRememberMe
        ? (refreshToken ?? state.refreshToken)
        : null;

    state = AuthState(
      userId: userId,
      email: email,
      fullName: fullName,
      displayName: displayName,
      accessToken: accessToken,
      refreshToken: effectiveRefreshToken,
      rememberMe: effectiveRememberMe,
    );
    final storage = ref.read(authStorageServiceProvider);
    unawaited(storage.persistAuth(state));
  }

  void clear() {
    _refreshInFlight = null;
    state = const AuthState();
    final storage = ref.read(authStorageServiceProvider);
    unawaited(storage.clearPersistedAuth());
  }

  Future<void> restoreFromStorage() async {
    final storage = ref.read(authStorageServiceProvider);
    state = await storage.restoreFromStorage();

    if (state.isAuthenticated &&
        state.rememberMe &&
        state.refreshToken != null &&
        state.refreshToken!.isNotEmpty &&
        _isJwtExpiredOrExpiringSoon(state.accessToken!)) {
      await refreshSessionIfNeeded(force: true);
    }
  }

  Future<String?> refreshSessionIfNeeded({bool force = false}) {
    final inFlight = _refreshInFlight;
    if (inFlight != null) {
      return inFlight;
    }

    final current = state;
    final refreshToken = current.refreshToken;
    if (!current.rememberMe || refreshToken == null || refreshToken.isEmpty) {
      return Future.value(null);
    }

    if (!force &&
        current.accessToken != null &&
        current.accessToken!.isNotEmpty &&
        !_isJwtExpiredOrExpiringSoon(current.accessToken!)) {
      return Future.value(current.accessToken);
    }

    final future = _performRefresh(refreshToken);
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    return future;
  }

  Future<String?> _performRefresh(String refreshToken) async {
    try {
      final tokens = await ref
          .read(authApiServiceProvider)
          .refreshSession(refreshToken: refreshToken);
      final current = state;
      if (!current.rememberMe) {
        return null;
      }

      setAuth(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        rememberMe: true,
        userId: current.userId,
        email: current.email,
        fullName: current.fullName,
        displayName: current.displayName,
      );
      return tokens.accessToken;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        clear();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  bool _isJwtExpiredOrExpiringSoon(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return true;
      }
      final normalized = base64Url.normalize(parts[1]);
      final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (payload is! Map<String, dynamic>) {
        return true;
      }
      final exp = payload['exp'];
      if (exp is! num) {
        return true;
      }
      final expiresAtMs = (exp * 1000).toInt();
      final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      return nowMs >= expiresAtMs - 60000;
    } catch (_) {
      return true;
    }
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

/// Provides the current access token (or null) for attaching to requests.
final authTokenProvider = Provider<String?>((ref) {
  return ref.watch(authNotifierProvider).accessToken;
});
