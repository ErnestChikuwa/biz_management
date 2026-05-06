import 'package:flutter/foundation.dart';

import '../data/tenant_history_model.dart';
import '../data/tenant_model.dart';
import '../data/tenant_repository.dart';

class TenantController extends ChangeNotifier {
  final TenantRepository repository;

  TenantController({
    required this.repository,
  });

  List<TenantModel> tenants = [];

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  int get activeTenants {
    return tenants.where((tenant) {
      return tenant.status.toLowerCase() == 'active';
    }).length;
  }

  double get totalMonthlyRent {
    return tenants.fold(0, (sum, tenant) => sum + tenant.monthlyRent);
  }

  int get occupiedProperties {
    return tenants
        .where((tenant) => tenant.currentHouseId > 0)
        .map((tenant) => tenant.currentHouseId)
        .toSet()
        .length;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    tenants = repository.getCachedTenants();
    showingCachedData = tenants.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      tenants = await repository.refreshTenants();
      showingCachedData = false;
    } catch (_) {
      error = tenants.isEmpty
          ? 'Could not load tenants. Please check your connection.'
          : 'Showing saved tenants. Could not refresh online data.';
      showingCachedData = tenants.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> captureTenant(TenantModel tenant) async {
    saving = true;
    notifyListeners();

    try {
      await repository.captureTenant(tenant);
      tenants = await repository.refreshTenants();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateTenant(TenantModel tenant) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateTenant(tenant);
      tenants = await repository.refreshTenants();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> moveTenant({
    required int tenantId,
    required int newAssetId,
    required double newMonthlyRent,
    required DateTime moveInDate,
    required String reason,
  }) async {
    await _runAction(
          () => repository.moveTenant(
        tenantId: tenantId,
        newAssetId: newAssetId,
        newMonthlyRent: newMonthlyRent,
        moveInDate: moveInDate,
        reason: reason,
      ),
    );

    tenants = await repository.refreshTenants();
  }

  Future<void> removeTenant(int id) async {
    await _runAction(() => repository.removeTenant(id));
    tenants = await repository.refreshTenants();
  }

  Future<List<TenantHistoryModel>> loadTenantHistory(int tenantId) async {
    return repository.loadTenantHistory(tenantId);
  }

  Future<void> downloadTenantsPdf() async {
    await _runAction(repository.downloadTenantsPdf);
  }

  Future<void> downloadTenantsExcel() async {
    await _runAction(repository.downloadTenantsExcel);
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