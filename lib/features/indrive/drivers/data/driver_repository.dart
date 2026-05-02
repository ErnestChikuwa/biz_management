import 'package:connectivity_plus/connectivity_plus.dart';

import 'driver_local_data_source.dart';
import 'driver_model.dart';
import 'driver_remote_data_source.dart';

class DriverRepository {
  final DriverRemoteDataSource remote;
  final DriverLocalDataSource local;

  DriverRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<DriverModel> getCachedDrivers() {
    return local.getDrivers();
  }

  Future<List<DriverModel>> refreshDrivers() async {
    if (!await hasInternet) return local.getDrivers();

    final drivers = await remote.loadDrivers();
    await local.saveDrivers(drivers);

    return drivers;
  }

  Future<void> addDriver(DriverModel driver) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Adding a driver requires internet.');
    }

    await remote.addDriver(driver);
    await local.saveDrivers(await remote.loadDrivers());
  }

  Future<void> updateDriver(DriverModel driver) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating a driver requires internet.');
    }

    await remote.updateDriver(driver);
    await local.saveDrivers(await remote.loadDrivers());
  }

  Future<void> switchVehicle({
    required int driverId,
    required int newVehicleId,
  }) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Switching vehicle requires internet.');
    }

    await remote.switchVehicle(
      driverId: driverId,
      newVehicleId: newVehicleId,
    );

    await local.saveDrivers(await remote.loadDrivers());
  }

  Future<void> suspendDriver(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Suspending a driver requires internet.');
    }

    await remote.suspendDriver(id);
    await local.saveDrivers(await remote.loadDrivers());
  }

  Future<void> endSuspension(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Ending suspension requires internet.');
    }

    await remote.endSuspension(id);
    await local.saveDrivers(await remote.loadDrivers());
  }

  Future<void> unemployDriver(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Unemploying a driver requires internet.');
    }

    await remote.unemployDriver(id);
    await local.saveDrivers(await remote.loadDrivers());
  }

  Future<void> deleteDriver(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Deleting a driver requires internet.');
    }

    await remote.deleteDriver(id);
    await local.saveDrivers(await remote.loadDrivers());
  }

  Future<void> restoreDriver(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Restoring a driver requires internet.');
    }

    await remote.restoreDriver(id);
    await local.saveDrivers(await remote.loadDrivers());
  }
}