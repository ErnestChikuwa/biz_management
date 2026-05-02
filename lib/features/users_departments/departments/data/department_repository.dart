import 'package:biz_management/features/users_departments/departments/data/department_local_data_source.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'department_model.dart';
import 'department_remote_data_source.dart';


class DepartmentRepository {
  final DepartmentRemoteDataSource remote;
  final DepartmentLocalDataSource local;

  DepartmentRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<DepartmentModel> getCachedDepartments() {
    return local.getDepartments();
  }

  Future<List<DepartmentModel>> refreshDepartments() async {
    final online = await hasInternet;

    if (!online) {
      return local.getDepartments();
    }

    final departments = await remote.loadDepartments();
    await local.saveDepartments(departments);

    return departments;
  }

  Future<void> addDepartment(DepartmentModel department) async {
    final online = await hasInternet;

    if (!online) {
      throw Exception('You are offline. Adding a department requires internet.');
    }

    await remote.addDepartment(department);

    final fresh = await remote.loadDepartments();
    await local.saveDepartments(fresh);
  }

  Future<void> deleteDepartment(int id) async {
    final online = await hasInternet;

    if (!online) {
      throw Exception('You are offline. Deleting a department requires internet.');
    }

    await remote.deleteDepartment(id);

    final fresh = await remote.loadDepartments();
    await local.saveDepartments(fresh);
  }
}