import 'package:connectivity_plus/connectivity_plus.dart';

import 'user_local_data_source.dart';
import 'user_model.dart';
import 'user_remote_data_source.dart';

class UserRepository {
  final UserRemoteDataSource remote;
  final UserLocalDataSource local;

  UserRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<UserModel> getCachedUsers() {
    return local.getUsers();
  }

  Future<List<UserModel>> refreshUsers() async {
    final online = await hasInternet;

    if (!online) return local.getUsers();

    final users = await remote.loadUsers();
    await local.saveUsers(users);
    return users;
  }

  Future<void> addUser(UserModel user) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Adding a user requires internet.');
    }

    await remote.addUser(user);
    await local.saveUsers(await remote.loadUsers());
  }

  Future<void> updateUser(UserModel user) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating a user requires internet.');
    }

    await remote.updateUser(user);
    await local.saveUsers(await remote.loadUsers());
  }

  Future<void> deleteUser(int id, String deletedBy) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Deleting a user requires internet.');
    }

    await remote.deleteUser(id, deletedBy);
    await local.saveUsers(await remote.loadUsers());
  }

  Future<void> changePassword({
    required String username,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Changing password requires internet.');
    }

    await remote.changePassword(
      username: username,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
