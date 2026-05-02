import 'package:flutter/foundation.dart';

import '../data/driver_model.dart';
import '../data/driver_repository.dart';

class DriverController extends ChangeNotifier {
  final DriverRepository repository;

  DriverController({
    required this.repository,
  });

  List<DriverModel> drivers = [];

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    drivers = repository.getCachedDrivers();
    showingCachedData = drivers.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      drivers = await repository.refreshDrivers();
      showingCachedData = false;
    } catch (_) {
      error = drivers.isEmpty
          ? 'Could not load drivers. Please check your connection.'
          : 'Showing saved drivers. Could not refresh online data.';
      showingCachedData = drivers.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> addDriver(DriverModel driver) async {
    saving = true;
    notifyListeners();

    try {
      await repository.addDriver(driver);
      drivers = await repository.refreshDrivers();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateDriver(DriverModel driver) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateDriver(driver);
      drivers = await repository.refreshDrivers();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> suspendDriver(int id) async {
    await _runAction(() => repository.suspendDriver(id));
  }

  Future<void> endSuspension(int id) async {
    await _runAction(() => repository.endSuspension(id));
  }

  Future<void> unemployDriver(int id) async {
    await _runAction(() => repository.unemployDriver(id));
  }

  Future<void> deleteDriver(int id) async {
    await _runAction(() => repository.deleteDriver(id));
  }

  Future<void> restoreDriver(int id) async {
    await _runAction(() => repository.restoreDriver(id));
  }

  Future<void> switchVehicle({
    required int driverId,
    required int newVehicleId,
  }) async {
    await _runAction(
          () => repository.switchVehicle(
        driverId: driverId,
        newVehicleId: newVehicleId,
      ),
    );
  }

  Future<void> _runAction(Future<void> Function() action) async {
    actionLoading = true;
    notifyListeners();

    try {
      await action();
      drivers = await repository.refreshDrivers();
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }
}