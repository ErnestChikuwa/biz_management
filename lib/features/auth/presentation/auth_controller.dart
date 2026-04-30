import 'package:flutter/foundation.dart';

import '../../../core/storage/secure_storage_service.dart';
import '../data/auth_service.dart';
import '../models/app_user.dart';

class AuthController extends ChangeNotifier {
  final AuthService authService = AuthService(
    storage: SecureStorageService(),
  );

  AppUser? _user;
  bool _loading = true;

  AppUser? get user => _user;
  bool get loading => _loading;
  bool get isLoggedIn => _user != null;

  Future<void> init() async {
    _loading = true;
    notifyListeners();

    _user = await authService.getLoggedInUser();

    _loading = false;
    notifyListeners();
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    _user = await authService.login(
      username: username,
      password: password,
    );

    notifyListeners();
  }

  Future<void> logout() async {
    await authService.logout();
    _user = null;
    notifyListeners();
  }
}