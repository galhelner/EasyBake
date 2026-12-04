import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_notifier.dart';

const _cloudRecipeServiceBaseUrl =
  'https://easybake-recipe-service-h7dtcrbhfbdthmcz.israelcentral-01.azurewebsites.net';
const _localRecipeServiceBaseUrlDefault = 'http://localhost:4000';
const _localRecipeServiceBaseUrlAndroidEmulator = 'http://10.0.2.2:4000';
const _cloudChatServiceBaseUrl = 
  'https://easybake-chat-service-hbh2ehahebd0b3au.swedencentral-01.azurewebsites.net';
const _localChatServiceBaseUrlDefault = 'http://localhost:4001';
const _localChatServiceBaseUrlAndroidEmulator = 'http://10.0.2.2:4001';
const _connectTimeout = Duration(seconds: 30);
const _sendTimeout = Duration(seconds: 30);
const _receiveTimeout = Duration(seconds: 90);

// Toggle with --dart-define=DEV_MODE=true to target local recipe-service.
const _devMode = bool.fromEnvironment('DEV_MODE', defaultValue: false);

// Optional override for local testing on physical devices or custom host IP.
// Example: --dart-define=LOCAL_API_BASE_URL=http://192.168.1.20:4000
const _localApiBaseUrlOverride = String.fromEnvironment(
  'LOCAL_API_BASE_URL',
  defaultValue: '',
);

// Optional override for local testing on physical devices or custom host IP.
// Example: --dart-define=LOCAL_CHAT_BASE_URL=http://192.168.1.20:4001
const _localChatBaseUrlOverride = String.fromEnvironment(
  'LOCAL_CHAT_BASE_URL',
  defaultValue: '',
);

// Inject via --dart-define=INTERNAL_APP_SECRET=... for non-hardcoded secret management.
const _internalAppSecret = String.fromEnvironment(
  'INTERNAL_APP_SECRET',
  defaultValue: '',
);

/// The base API client used for authenticated endpoints (recipes + auth).
///
/// By default this points to the hosted recipe-service endpoint.
String _resolveLocalBaseUrl() {
  final override = _localApiBaseUrlOverride.trim();
  if (override.isNotEmpty) {
    return override;
  }

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return _localRecipeServiceBaseUrlAndroidEmulator;
  }

  return _localRecipeServiceBaseUrlDefault;
}

String _resolveLocalChatBaseUrl() {
  final override = _localChatBaseUrlOverride.trim();
  if (override.isNotEmpty) {
    return override;
  }

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return _localChatServiceBaseUrlAndroidEmulator;
  }

  return _localChatServiceBaseUrlDefault;
}

final dioProvider = Provider<Dio>((ref) {
  final resolvedBaseUrl = _devMode ? _resolveLocalBaseUrl() : _cloudRecipeServiceBaseUrl;
  debugPrint('[EasyBake] API baseUrl: $resolvedBaseUrl (DEV_MODE=$_devMode)');

  final dio = Dio(
    BaseOptions(
      baseUrl: resolvedBaseUrl,
      connectTimeout: _connectTimeout,
      sendTimeout: _sendTimeout,
      receiveTimeout: _receiveTimeout,
      headers: {
        'X-App-Secret': _internalAppSecret,
      },
    ),
  );

  // Add interceptors - this code runs once per provider lifecycle

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.extra['skipAuth'] != true) {
          final token = ref.read(authTokenProvider);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        handler.next(response);
      },
      onError: (error, handler) async {
        final statusCode = error.response?.statusCode;
        final extra = error.requestOptions.extra;

        if (statusCode == 401 &&
            extra['skipAuthRefresh'] != true &&
            extra['_retriedAuthRefresh'] != true) {
          final authState = ref.read(authNotifierProvider);
          if (authState.rememberMe &&
              authState.refreshToken != null &&
              authState.refreshToken!.isNotEmpty) {
            final newToken = await ref
                .read(authNotifierProvider.notifier)
                .refreshSessionIfNeeded(force: true);
            if (newToken != null && newToken.isNotEmpty) {
              final retryOptions = error.requestOptions;
              retryOptions.headers['Authorization'] = 'Bearer $newToken';
              retryOptions.extra['_retriedAuthRefresh'] = true;
              try {
                final retryResponse = await dio.fetch<dynamic>(retryOptions);
                handler.resolve(retryResponse);
                return;
              } on DioException catch (retryError) {
                handler.next(retryError);
                return;
              }
            }
          }

          ref.read(authNotifierProvider.notifier).clear();
        }
        handler.next(error);
      },
    ),
  );

  return dio;
});

final chatServiceBaseUrlProvider = Provider<String>((ref) {
  final resolvedBaseUrl = _devMode ? _resolveLocalChatBaseUrl() : _cloudChatServiceBaseUrl;
  debugPrint('[EasyBake] Chat baseUrl: $resolvedBaseUrl (DEV_MODE=$_devMode)');
  return resolvedBaseUrl;
});
