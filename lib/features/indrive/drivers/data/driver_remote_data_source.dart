import '../../../../core/network/api_client.dart';
import 'driver_model.dart';

class DriverRemoteDataSource {
  final ApiClient apiClient;

  DriverRemoteDataSource({
    required this.apiClient,
  });

  Future<List<DriverModel>> loadDrivers() async {
    final response = await apiClient.dio.get(
      '/indrive/Drivers/load-drivers',
    );

    final data = response.data as List;

    return data
        .map((item) => DriverModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<DriverModel>> loadActiveDrivers() async {
    final response = await apiClient.dio.get(
      '/indrive/Drivers/get-active-drivers',
    );

    final data = response.data as List;

    return data
        .map((item) => DriverModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<DriverModel>> loadDeletedDrivers() async {
    final response = await apiClient.dio.get(
      '/indrive/Drivers/load-deleted-drivers',
    );

    final data = response.data as List;

    return data
        .map((item) => DriverModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> addDriver(DriverModel driver) async {
    await apiClient.dio.post(
      '/indrive/Drivers/add-driver',
      data: driver.toCreateJson(),
    );
  }

  Future<void> updateDriver(DriverModel driver) async {
    await apiClient.dio.post(
      '/indrive/Drivers/update-driver/${driver.id}',
      data: driver.toUpdateJson(),
    );
  }

  Future<void> switchVehicle({
    required int driverId,
    required int newVehicleId,
  }) async {
    await apiClient.dio.post(
      '/indrive/Drivers/switch-vehicle/$driverId',
      data: {
        'newVehicleId': newVehicleId,
      },
    );
  }

  Future<void> suspendDriver(int id) async {
    await apiClient.dio.post('/indrive/Drivers/suspend/$id');
  }

  Future<void> endSuspension(int id) async {
    await apiClient.dio.post('/indrive/Drivers/end-suspension/$id');
  }

  Future<void> unemployDriver(int id) async {
    await apiClient.dio.post('/indrive/Drivers/unemploy-driver/$id');
  }

  Future<void> deleteDriver(int id) async {
    await apiClient.dio.post('/indrive/Drivers/delete-driver/$id');
  }

  Future<void> restoreDriver(int deletedDriverId) async {
    await apiClient.dio.post(
      '/indrive/Drivers/restore/$deletedDriverId',
    );
  }
}