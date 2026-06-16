import 'package:flutter/foundation.dart';

import '../data/vehicle_model.dart';
import '../data/vehicle_repository.dart';

class VehicleController extends ChangeNotifier {
  final VehicleRepository repository;

  VehicleController({required this.repository});

  List<VehicleModel> vehicles = [];

  bool loading = false;
  bool refreshing = false;
  bool actionLoading = false;
  String? error;
  bool showingCachedData = false;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    vehicles = repository.getCachedVehicles();
    showingCachedData = vehicles.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      vehicles = await repository.refreshVehicles();
      showingCachedData = false;
    } catch (e) {
      error = vehicles.isEmpty
          ? 'Could not load vehicles. Please check your connection.'
          : 'Showing saved vehicles. Could not refresh online data.';
      showingCachedData = vehicles.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> addVehicle(VehicleModel vehicle) async {
    await repository.addVehicle(vehicle);
    vehicles = await repository.refreshVehicles();
    notifyListeners();
  }

  Future<void> updateVehicle(VehicleModel vehicle) async {
    await repository.updateVehicle(vehicle);
    vehicles = await repository.refreshVehicles();
    notifyListeners();
  }

  Future<void> deleteVehicle(int id) async {
    await repository.deleteVehicle(id);
    vehicles = await repository.refreshVehicles();
    notifyListeners();
  }

  Future<void> downloadAssetRegisterPdf() async {
    await _runAction(repository.downloadAssetRegisterPdf);
  }

  Future<void> downloadAssetRegisterExcel() async {
    await _runAction(repository.downloadAssetRegisterExcel);
  }

  Future<void> _runAction(Future<void> Function() action) async {
    actionLoading = true;
    notifyListeners();

    try {
      await action();
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }
}
