import 'package:connectivity_plus/connectivity_plus.dart';

import 'vehicle_local_data_source.dart';
import 'vehicle_model.dart';
import 'vehicle_remote_data_source.dart';

class VehicleRepository {
  final VehicleRemoteDataSource remote;
  final VehicleLocalDataSource local;

  VehicleRepository({required this.remote, required this.local});

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<VehicleModel> getCachedVehicles() {
    return local.getVehicles();
  }

  Future<List<VehicleModel>> refreshVehicles() async {
    final online = await hasInternet;

    if (!online) {
      return local.getVehicles();
    }

    final vehicles = await remote.loadVehicles();
    await local.saveVehicles(vehicles);

    return vehicles;
  }

  Future<void> addVehicle(VehicleModel vehicle) async {
    final online = await hasInternet;

    if (!online) {
      throw Exception('You are offline. Add vehicle requires internet.');
    }

    await remote.addVehicle(vehicle);

    final fresh = await remote.loadVehicles();
    await local.saveVehicles(fresh);
  }

  Future<void> updateVehicle(VehicleModel vehicle) async {
    final online = await hasInternet;

    if (!online) {
      throw Exception('You are offline. Update vehicle requires internet.');
    }

    await remote.updateVehicle(vehicle);

    final fresh = await remote.loadVehicles();
    await local.saveVehicles(fresh);
  }

  Future<void> deleteVehicle(int id) async {
    final online = await hasInternet;

    if (!online) {
      throw Exception('You are offline. Delete vehicle requires internet.');
    }

    await remote.deleteVehicle(id);

    final fresh = await remote.loadVehicles();
    await local.saveVehicles(fresh);
  }

  Future<void> downloadAssetRegisterPdf() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadAssetRegisterPdf();
  }

  Future<void> downloadAssetRegisterExcel() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadAssetRegisterExcel();
  }
}
