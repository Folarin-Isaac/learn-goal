import 'package:dio/dio.dart';
import 'package:lengoal/core/constants/app_constants.dart';
import 'package:lengoal/core/env/env.dart';
import 'package:lengoal/core/network/interceptors/auth_interceptor.dart';
import 'package:lengoal/core/network/interceptors/reachability_interceptor.dart';
import 'package:lengoal/core/network/network_info.dart';
import 'package:lengoal/core/storage/secure_storage_service.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

class ApiClient {
  new(
    SecureStorageService secureStorage, {
    required NetworkInfo networkInfo,
    bool enableLogging = false,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: Env.baseUrl,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors
      ..add(ReachabilityInterceptor(networkInfo))
      ..add(AuthInterceptor(secureStorage, dio));
    if (enableLogging) {
      dio.interceptors.add(PrettyDioLogger(requestBody: true));
    }
  }

  late final Dio dio;
}
