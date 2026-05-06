import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_client.dart';
import 'tenant_history_model.dart';
import 'tenant_model.dart';

class TenantRemoteDataSource {
  final ApiClient apiClient;

  TenantRemoteDataSource({
    required this.apiClient,
  });

  Future<List<TenantModel>> loadTenants() async {
    final response = await apiClient.dio.get(
      '/realestate/TenantsManagement/load-tenants',
    );

    final data = response.data as List;

    return data
        .map((item) => TenantModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> captureTenant(TenantModel tenant) async {
    await apiClient.dio.post(
      '/realestate/TenantsManagement/capture-tenant',
      data: tenant.toCreateJson(),
    );
  }

  Future<void> updateTenant(TenantModel tenant) async {
    await apiClient.dio.put(
      '/realestate/TenantsManagement/update-tenant/${tenant.id}',
      data: tenant.toUpdateJson(),
    );
  }

  Future<void> moveTenant({
    required int tenantId,
    required int newAssetId,
    required double newMonthlyRent,
    required DateTime moveInDate,
    required String reason,
  }) async {
    await apiClient.dio.post(
      '/realestate/TenantsManagement/move-tenant/$tenantId',
      data: {
        'newAssetId': newAssetId,
        'newMonthlyRent': newMonthlyRent,
        'moveInDate': moveInDate.toIso8601String(),
        'reason': reason,
      },
    );
  }

  Future<void> removeTenant(int id) async {
    await apiClient.dio.delete(
      '/realestate/TenantsManagement/remove-tenant/$id',
    );
  }

  Future<List<TenantHistoryModel>> loadTenantHistory(int tenantId) async {
    final response = await apiClient.dio.get(
      '/realestate/TenantsManagement/load-tenant-history/$tenantId',
    );

    final data = response.data as List;

    return data
        .map(
          (item) => TenantHistoryModel.fromJson(
        Map<String, dynamic>.from(item),
      ),
    )
        .toList();
  }

  Future<String> downloadTenantsPdf() async {
    return _downloadFile(
      endpoint: '/realestate/TenantsManagement/download-tenants-report-pdf',
      fallbackFileName: 'TenantsReport.pdf',
    );
  }

  Future<String> downloadTenantsExcel() async {
    return _downloadFile(
      endpoint: '/realestate/TenantsManagement/download-tenants-report-excel',
      fallbackFileName: 'TenantsReport.xlsx',
    );
  }

  Future<String> _downloadFile({
    required String endpoint,
    required String fallbackFileName,
  }) async {
    final directory = await getApplicationDocumentsDirectory();

    final response = await apiClient.dio.get(
      endpoint,
      options: Options(responseType: ResponseType.bytes),
    );

    final fileName = _extractFilename(
      response.headers.value('content-disposition'),
      fallbackFileName,
    );

    final file = File('${directory.path}/$fileName');

    await file.writeAsBytes(response.data as List<int>);
    await OpenFilex.open(file.path);

    return file.path;
  }

  String _extractFilename(String? disposition, String fallback) {
    if (disposition == null) return fallback;

    final match = RegExp(r"filename\*?=(?:UTF-8'')?([^;]+)")
        .firstMatch(disposition);

    if (match == null) return fallback;

    return Uri.decodeFull(
      match.group(1)!.replaceAll('"', '').trim(),
    );
  }
}