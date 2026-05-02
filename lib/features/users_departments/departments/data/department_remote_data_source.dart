import '../../../../core/network/api_client.dart';
import 'department_model.dart';

class DepartmentRemoteDataSource {
  final ApiClient apiClient;

  DepartmentRemoteDataSource({
    required this.apiClient,
  });

  Future<List<DepartmentModel>> loadDepartments() async {
    final response = await apiClient.dio.get('/Departments');

    final data = response.data as List;

    return data
        .map(
          (item) => DepartmentModel.fromJson(
        Map<String, dynamic>.from(item),
      ),
    )
        .toList();
  }

  Future<void> addDepartment(DepartmentModel department) async {
    await apiClient.dio.post(
      '/Departments',
      data: department.toCreateJson(),
    );
  }

  Future<void> deleteDepartment(int id) async {
    await apiClient.dio.delete('/Departments/$id');
  }
}