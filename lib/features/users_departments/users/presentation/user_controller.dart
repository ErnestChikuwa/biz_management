import 'package:flutter/foundation.dart';

import '../data/user_model.dart';
import '../data/user_repository.dart';

class UserController extends ChangeNotifier {
  final UserRepository repository;

  UserController({required this.repository});

  List<UserModel> users = [];

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool deleting = false;
  bool showingCachedData = false;

  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    users = repository.getCachedUsers();
    showingCachedData = users.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      users = await repository.refreshUsers();
      showingCachedData = false;
    } catch (_) {
      error = users.isEmpty
          ? 'Could not load users. Please check your connection.'
          : 'Showing saved users. Could not refresh online data.';
      showingCachedData = users.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> addUser(UserModel user) async {
    saving = true;
    notifyListeners();

    try {
      await repository.addUser(user);
      users = await repository.refreshUsers();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateUser(UserModel user) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateUser(user);
      users = await repository.refreshUsers();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> deleteUser(int id, String deletedBy) async {
    deleting = true;
    notifyListeners();

    try {
      await repository.deleteUser(id, deletedBy);
      users = await repository.refreshUsers();
    } finally {
      deleting = false;
      notifyListeners();
    }
  }
}
