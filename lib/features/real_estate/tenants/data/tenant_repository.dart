import 'package:connectivity_plus/connectivity_plus.dart';

import 'tenant_history_model.dart';
import 'tenant_local_data_source.dart';
import 'tenant_model.dart';
import 'tenant_remote_data_source.dart';

class TenantRepository {
  final TenantRemoteDataSource remote;
  final TenantLocalDataSource local;

  TenantRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<TenantModel> getCachedTenants() => local.getTenants();

  Future<List<TenantModel>> refreshTenants() async {
    if (!await hasInternet) return local.getTenants();

    final tenants = await remote.loadTenants();
    await local.saveTenants(tenants);

    return tenants;
  }

  Future<void> captureTenant(TenantModel tenant) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Capturing a tenant requires internet.');
    }

    await remote.captureTenant(tenant);
    await local.saveTenants(await remote.loadTenants());
  }

  Future<void> updateTenant(TenantModel tenant) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating a tenant requires internet.');
    }

    await remote.updateTenant(tenant);
    await local.saveTenants(await remote.loadTenants());
  }

  Future<void> moveTenant({
    required int tenantId,
    required int newAssetId,
    required double newMonthlyRent,
    required DateTime moveInDate,
    required String reason,
  }) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Moving a tenant requires internet.');
    }

    await remote.moveTenant(
      tenantId: tenantId,
      newAssetId: newAssetId,
      newMonthlyRent: newMonthlyRent,
      moveInDate: moveInDate,
      reason: reason,
    );

    await local.saveTenants(await remote.loadTenants());
  }

  Future<void> removeTenant(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Removing a tenant requires internet.');
    }

    await remote.removeTenant(id);
    await local.saveTenants(await remote.loadTenants());
  }

  Future<List<TenantHistoryModel>> loadTenantHistory(int tenantId) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Tenant history requires internet.');
    }

    return remote.loadTenantHistory(tenantId);
  }

  Future<void> downloadTenantsPdf() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadTenantsPdf();
  }

  Future<void> downloadTenantsExcel() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadTenantsExcel();
  }
}