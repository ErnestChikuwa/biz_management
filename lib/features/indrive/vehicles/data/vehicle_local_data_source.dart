import 'package:hive/hive.dart';

import 'vehicle_model.dart';

class VehicleLocalDataSource {
  static const String boxName = 'vehicles_box';
  static const String vehiclesKey = 'vehicles';

  final Box box = Hive.box(boxName);

  Future<void> saveVehicles(List<VehicleModel> vehicles) async {
    await box.put(
      vehiclesKey,
      vehicles.map((vehicle) => vehicle.toJson()).toList(),
    );
  }

  List<VehicleModel> getVehicles() {
    final raw = box.get(vehiclesKey);

    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map(
            (item) => Map<String, dynamic>.from(item as Map),
      ),
    );

    return list.map(VehicleModel.fromJson).toList();
  }

  Future<void> clearVehicles() async {
    await box.delete(vehiclesKey);
  }
}