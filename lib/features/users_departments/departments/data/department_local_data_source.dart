import 'package:hive/hive.dart';

import 'department_model.dart';

class DepartmentLocalDataSource {
  static const String boxName = 'departments_box';
  static const String departmentsKey = 'departments';

  final Box box = Hive.box(boxName);

  Future<void> saveDepartments(List<DepartmentModel> departments) async {
    await box.put(
      departmentsKey,
      departments.map((department) => department.toJson()).toList(),
    );
  }

  List<DepartmentModel> getDepartments() {
    final raw = box.get(departmentsKey);

    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map(
            (item) => Map<String, dynamic>.from(item as Map),
      ),
    );

    return list.map(DepartmentModel.fromJson).toList();
  }

  Future<void> clearDepartments() async {
    await box.delete(departmentsKey);
  }
}