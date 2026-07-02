import '../../../../core/network/api_client.dart';
import 'user_model.dart';

class UserRemoteDataSource {
  final ApiClient apiClient;

  UserRemoteDataSource({required this.apiClient});

  Future<List<UserModel>> loadUsers() async {
    final response = await apiClient.dio.get('/Users');
    final data = response.data as List;

    return data
        .map((item) => UserModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<UserModel> getUser(int id) async {
    final response = await apiClient.dio.get('/Users/$id');

    return UserModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<UserModel> addUser(UserModel user) async {
    final response = await apiClient.dio.post(
      '/Users',
      data: user.toCreateJson(),
    );

    return UserModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<UserModel> updateUser(UserModel user) async {
    final response = await apiClient.dio.put(
      '/Users/${user.id}',
      data: user.toUpdateJson(),
    );

    return UserModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<void> deleteUser(int id, String deletedBy) async {
    await apiClient.dio.delete(
      '/Users/$id/delete',
      queryParameters: {'deletedBy': deletedBy},
    );
  }

  Future<void> changePassword({
    required String username,
    required String currentPassword,
    required String newPassword,
  }) async {
    await apiClient.dio.post(
      '/Users/change-password',
      data: {
        'username': username,
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }
}
