import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import 'vehicle_model.dart';

class VehicleRemoteDataSource {
  final ApiClient apiClient;

  VehicleRemoteDataSource({
    required this.apiClient,
  });

  Future<List<VehicleModel>> loadVehicles() async {
    final response = await apiClient.dio.get(
      '/indrive/Vehicles/load-vehicles',
    );

    final data = response.data as List;

    return data
        .map((item) => VehicleModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> addVehicle(VehicleModel vehicle) async {
    await apiClient.dio.post(
      '/indrive/Vehicles/add-vehicle',
      data: vehicle.toCreateJson(),
    );
  }

  Future<void> updateVehicle(VehicleModel vehicle) async {

    await apiClient.dio.put(
      '/indrive/Vehicles/update-vehicle/${vehicle.id}',
        data:  vehicle.toUpdateJson(),
    );
  }

  Future<void> deleteVehicle(int id) async {
    await apiClient.dio.post(
      '/indrive/Vehicles/delete-vehicle$id',
    );
  }
}