import 'package:hive/hive.dart';

import 'tenant_model.dart';

class TenantLocalDataSource {
  static const String boxName = 'real_estate_tenants_box';
  static const String tenantsKey = 'tenants';

  final Box box = Hive.box(boxName);

  Future<void> saveTenants(List<TenantModel> tenants) async {
    await box.put(
      tenantsKey,
      tenants.map((tenant) => tenant.toJson()).toList(),
    );
  }

  List<TenantModel> getTenants() {
    final raw = box.get(tenantsKey);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(TenantModel.fromJson).toList();
  }
}