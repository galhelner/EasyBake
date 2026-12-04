/// A simple auth state used throughout the app.
class AuthState {
  final String? userId;
  final String? email;
  final String? fullName;
  final String? displayName;
  final String? accessToken;
  final String? refreshToken;
  final bool rememberMe;

  const AuthState({
    this.userId,
    this.email,
    this.fullName,
    this.displayName,
    this.accessToken,
    this.refreshToken,
    this.rememberMe = false,
  });

  bool get isAuthenticated => accessToken != null && accessToken!.isNotEmpty;
}
