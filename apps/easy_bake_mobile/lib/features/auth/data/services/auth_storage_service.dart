import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/auth_state.dart';

class AuthStorageService {
  static const _kAccessTokenKey = 'auth.accessToken';
  static const _kRefreshTokenKey = 'auth.refreshToken';
  static const _kRememberMeKey = 'auth.rememberMe';
  static const _kUserIdKey = 'auth.userId';
  static const _kEmailKey = 'auth.email';
  static const _kFullNameKey = 'auth.fullName';
  static const _kDisplayNameKey = 'auth.displayName';

  Future<AuthState> restoreFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAccessTokenKey);

    if (token == null || token.isEmpty) {
      return const AuthState();
    }

    final rememberMe = prefs.getBool(_kRememberMeKey) ?? false;
    final refreshToken = rememberMe ? prefs.getString(_kRefreshTokenKey) : null;

    return AuthState(
      accessToken: token,
      refreshToken: refreshToken,
      rememberMe: rememberMe,
      userId: prefs.getString(_kUserIdKey),
      email: prefs.getString(_kEmailKey),
      fullName: prefs.getString(_kFullNameKey),
      displayName: prefs.getString(_kDisplayNameKey),
    );
  }

  Future<void> persistAuth(AuthState authState) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccessTokenKey, authState.accessToken ?? '');
    await prefs.setBool(_kRememberMeKey, authState.rememberMe);

    final refreshToken = authState.refreshToken;
    if (authState.rememberMe &&
        refreshToken != null &&
        refreshToken.isNotEmpty) {
      await prefs.setString(_kRefreshTokenKey, refreshToken);
    } else {
      await prefs.remove(_kRefreshTokenKey);
    }

    final userId = authState.userId;
    final email = authState.email;
    final fullName = authState.fullName;
    final displayName = authState.displayName;

    if (userId != null && userId.isNotEmpty) {
      await prefs.setString(_kUserIdKey, userId);
    } else {
      await prefs.remove(_kUserIdKey);
    }

    if (email != null && email.isNotEmpty) {
      await prefs.setString(_kEmailKey, email);
    } else {
      await prefs.remove(_kEmailKey);
    }

    if (fullName != null && fullName.isNotEmpty) {
      await prefs.setString(_kFullNameKey, fullName);
    } else {
      await prefs.remove(_kFullNameKey);
    }

    if (displayName != null && displayName.isNotEmpty) {
      await prefs.setString(_kDisplayNameKey, displayName);
    } else {
      await prefs.remove(_kDisplayNameKey);
    }
  }

  Future<void> clearPersistedAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessTokenKey);
    await prefs.remove(_kRefreshTokenKey);
    await prefs.remove(_kRememberMeKey);
    await prefs.remove(_kUserIdKey);
    await prefs.remove(_kEmailKey);
    await prefs.remove(_kFullNameKey);
    await prefs.remove(_kDisplayNameKey);
  }
}

final authStorageServiceProvider = Provider<AuthStorageService>((ref) {
  return AuthStorageService();
});
