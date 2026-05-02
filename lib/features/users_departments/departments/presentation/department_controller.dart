import 'package:flutter/foundation.dart';

import '../data/department_model.dart';
import '../data/department_repository.dart';

class DepartmentController extends ChangeNotifier {
  final DepartmentRepository repository;

  DepartmentController({
    required this.repository,
  });

  List<DepartmentModel> departments = [];

  bool loading = false;
  bool refreshing = false;
  bool adding = false;
  bool deleting = false;
  bool showingCachedData = false;

  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    departments = repository.getCachedDepartments();
    showingCachedData = departments.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      departments = await repository.refreshDepartments();
      showingCachedData = false;
    } catch (_) {
      error = departments.isEmpty
          ? 'Could not load departments. Please check your connection.'
          : 'Showing saved departments. Could not refresh online data.';
      showingCachedData = departments.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> addDepartment(DepartmentModel department) async {
    adding = true;
    notifyListeners();

    try {
      await repository.addDepartment(department);
      departments = await repository.refreshDepartments();
    } finally {
      adding = false;
      notifyListeners();
    }
  }

  Future<void> deleteDepartment(int id) async {
    deleting = true;
    notifyListeners();

    try {
      await repository.deleteDepartment(id);
      departments = await repository.refreshDepartments();
    } finally {
      deleting = false;
      notifyListeners();
    }
  }
}