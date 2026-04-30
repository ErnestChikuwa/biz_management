import 'package:dio/dio.dart';

import '../config/env.dart';
import '../../features/auth/data/auth_service.dart';

class ApiClient {
  final AuthService authService;

  late final Dio dio;

  ApiClient({required this.authService}) {
    dio =
        Dio(
            BaseOptions(
              baseUrl: Env.apiBaseUrl,
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
              headers: {
                'accept': '*/*',
                'Content-Type': 'application/json',
              },
            ),
          )
          ..interceptors.add(
            LogInterceptor(requestBody: true, responseBody: true),
          )
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (options, handler) async {
                final token = await authService.getValidToken();

                if (token != null) {
                  options.headers['Authorization'] = 'Bearer $token';
                }

                handler.next(options);
              },
              onError: (error, handler) async {
                if (error.response?.statusCode == 401) {
                  await authService.logout();
                }

                handler.next(error);
              },
            ),
          );
  }
}
