import 'package:dio/dio.dart';
import 'package:lengoal/core/constants/storage_keys.dart';
import 'package:lengoal/core/network/auth_api_endpoints.dart';
import 'package:lengoal/core/storage/secure_storage_service.dart';

// Attaches the bearer token to requests, and on a 401 tries one silent
// refresh before giving up. Refresh uses a bare Dio so it can't recurse.
// Access tokens only live ~30 minutes, so this path runs constantly.
class AuthInterceptor extends Interceptor {
  new(this._secureStorage, this._dio);

  final SecureStorageService _secureStorage;
  final Dio _dio;

  // Tracks an in-flight refresh so concurrent 401s share one call.
  Future<String?>? _refreshInFlight;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _secureStorage.read(StorageKeys.accessToken);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  // Anonymous endpoints — a 401 here means bad credentials, not an
  // expired token, so never trigger a refresh. change-password is
  // anonymous too (it authenticates with the old password).
  static const Set<String> _publicAuthEndpoints = {
    AuthApiEndpoints.signUp,
    AuthApiEndpoints.confirmEmail,
    AuthApiEndpoints.login,
    AuthApiEndpoints.resendOtp,
    AuthApiEndpoints.forgotPassword,
    AuthApiEndpoints.resetPassword,
    AuthApiEndpoints.changePassword,
    AuthApiEndpoints.refreshToken,
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;
    final isPublicAuthEndpoint = _publicAuthEndpoints.contains(
      err.requestOptions.path,
    );
    if (!isUnauthorized || isPublicAuthEndpoint) {
      handler.next(err);
      return;
    }

    // Concurrent 401s share one refresh call, not one each.
    final String? newAccessToken;
    try {
      newAccessToken = await (_refreshInFlight ??= _refresh());
    } on DioException {
      // Refresh couldn't reach the server — keep the session so a flaky
      // connection doesn't log the user out.
      handler.next(err);
      return;
    } finally {
      _refreshInFlight = null;
    }

    if (newAccessToken == null) {
      await _secureStorage.delete(StorageKeys.accessToken);
      await _secureStorage.delete(StorageKeys.refreshToken);
      handler.next(err);
      return;
    }

    try {
      final retryOptions = err.requestOptions
        ..headers['Authorization'] = 'Bearer $newAccessToken';
      final response = await _dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  // Body is RefreshTokenCommand { refreshToken }. The endpoint is
  // anonymous, but its summary mentions "the active session", so the
  // expired access token (which carries session_id) is sent along too.
  // Returns null when the server rejects the refresh; rethrows when it
  // can't be reached at all.
  Future<String?> _refresh() async {
    final refreshToken = await _secureStorage.read(StorageKeys.refreshToken);
    if (refreshToken == null || refreshToken.isEmpty) return null;
    final accessToken = await _secureStorage.read(StorageKeys.accessToken);

    try {
      final response = await Dio(BaseOptions(baseUrl: _dio.options.baseUrl))
          .post<Map<String, dynamic>>(
            AuthApiEndpoints.refreshToken,
            data: {'refreshToken': refreshToken},
            options: Options(
              headers: {
                'Content-Type': 'application/json',
                if (accessToken != null && accessToken.isNotEmpty)
                  'Authorization': 'Bearer $accessToken',
              },
            ),
          );
      final data = response.data?['data'] as Map<String, dynamic>?;
      final newAccessToken = data?['userToken'] as String?;
      final newRefreshToken = data?['refreshToken'] as String?;
      if (newAccessToken == null || newRefreshToken == null) return null;

      await _secureStorage.write(StorageKeys.accessToken, newAccessToken);
      await _secureStorage.write(StorageKeys.refreshToken, newRefreshToken);
      return newAccessToken;
    } on DioException catch (e) {
      if (e.response == null) rethrow;
      return null;
    }
  }
}
