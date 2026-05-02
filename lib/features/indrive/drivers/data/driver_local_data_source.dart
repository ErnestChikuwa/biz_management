import 'package:hive/hive.dart';

import 'driver_model.dart';

class DriverLocalDataSource {
  static const String boxName = 'drivers_box';
  static const String driversKey = 'drivers';

  final Box box = Hive.box(boxName);

  Future<void> saveDrivers(List<DriverModel> drivers) async {
    await box.put(
      driversKey,
      drivers.map((driver) => driver.toJson()).toList(),
    );
  }

  List<DriverModel> getDrivers() {
    final raw = box.get(driversKey);

    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map(
            (item) => Map<String, dynamic>.from(item as Map),
      ),
    );

    return list.map(DriverModel.fromJson).toList();
  }
}