import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_client.dart';
import 'vehicle_model.dart';

class VehicleRemoteDataSource {
  final ApiClient apiClient;

  VehicleRemoteDataSource({required this.apiClient});

  Future<List<VehicleModel>> loadVehicles() async {
    final response = await apiClient.dio.get('/indrive/Vehicles/load-vehicles');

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
      data: vehicle.toUpdateJson(),
    );
  }

  Future<void> deleteVehicle(int id) async {
    await apiClient.dio.post('/indrive/Vehicles/delete-vehicle$id');
  }

  Future<String> downloadAssetRegisterPdf() {
    return _downloadFile(
      endpoint: '/indrive/Vehicles/download-asset-register-report/pdf',
      fallbackFileName: 'VehicleAssetRegisterReport.pdf',
    );
  }

  Future<String> downloadAssetRegisterExcel() {
    return _downloadFile(
      endpoint: '/indrive/Vehicles/download-asset-register-report/excel',
      fallbackFileName: 'VehicleAssetRegisterReport.xlsx',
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

    final match = RegExp(
      r"filename\*?=(?:UTF-8'')?([^;]+)",
    ).firstMatch(disposition);

    if (match == null) return fallback;

    return Uri.decodeFull(match.group(1)!.replaceAll('"', '').trim());
  }
}
