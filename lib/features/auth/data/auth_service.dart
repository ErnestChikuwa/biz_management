import 'package:dio/dio.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

import '../../../core/config/env.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../models/app_user.dart';

class AuthService {
  final SecureStorageService storage;

  AuthService({
    required this.storage,
  });

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'accept': 'text/plain',
        'Content-Type': 'application/json',
      },
    ),
  );

  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final response = await _dio.post(
      '/Auth/login',
      data: {
        'username': username,
        'password': password,
      },
    );

    final token = response.data['token']?.toString();

    if (token == null || token.isEmpty) {
      throw Exception('Login failed. Token was not returned.');
    }

    if (JwtDecoder.isExpired(token)) {
      throw Exception('Login failed. Token is already expired.');
    }

    await storage.saveToken(token);

    final claims = JwtDecoder.decode(token);
    return AppUser.fromJwtClaims(claims);
  }

  Future<AppUser?> getLoggedInUser() async {
    final token = await storage.getToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    if (JwtDecoder.isExpired(token)) {
      await logout();
      return null;
    }

    final claims = JwtDecoder.decode(token);
    return AppUser.fromJwtClaims(claims);
  }

  Future<String?> getValidToken() async {
    final token = await storage.getToken();

    if (token == null || token.isEmpty) return null;

    if (JwtDecoder.isExpired(token)) {
      await logout();
      return null;
    }

    return token;
  }

  Future<void> logout() async {
    await storage.clearToken();
  }
}