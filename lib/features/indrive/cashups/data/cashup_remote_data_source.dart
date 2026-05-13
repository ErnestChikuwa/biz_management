import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_client.dart';
import 'cashup_model.dart';

class CashUpRemoteDataSource {
  final ApiClient apiClient;

  CashUpRemoteDataSource({
    required this.apiClient,
  });

  Future<List<CashUpModel>> loadCashUps() async {
    final response = await apiClient.dio.get('/indrive/CashUps');

    final data = response.data as List;

    return data
        .map(
          (item) => CashUpModel.fromJson(
        Map<String, dynamic>.from(item),
      ),
    )
        .toList();
  }

  Future<void> addCashUp(CashUpModel cashUp) async {
    await apiClient.dio.post(
      '/indrive/CashUps',
      data: cashUp.toCreateJson(),
    );
  }

  Future<void> updateCashUp(CashUpModel cashUp) async {
    await apiClient.dio.put(
      '/indrive/CashUps/${cashUp.id}',
      data: cashUp.toUpdateJson(),
    );
  }

  Future<void> requestReversal(int id) async {
    await apiClient.dio.post('/indrive/CashUps/$id/request-reversal');
  }

  Future<void> approveReversal(int id) async {
    await apiClient.dio.post('/indrive/CashUps/approve-reversal/$id');
  }

  Future<String> downloadAllCashUpsPdf({
    required String startDate,
    required String endDate,
  }) async {
    return _downloadFile(
      endpoint:
      '/indrive/CashUps/reports/all-cashups/pdf?startDate=$startDate&endDate=$endDate',
      fallbackFileName: 'AllCashUps.pdf',
    );
  }

  Future<String> downloadAllCashUpsExcel({
    required String startDate,
    required String endDate,
  }) async {
    return _downloadFile(
      endpoint:
      '/indrive/CashUps/reports/all-cashups/excel?startDate=$startDate&endDate=$endDate',
      fallbackFileName: 'AllCashUps.xlsx',
    );
  }

  Future<String> downloadUserCashUpsPdf({
    required int userId,
    required String startDate,
    required String endDate,
  }) async {
    return _downloadFile(
      endpoint:
      '/indrive/CashUps/reports/by-user/$userId/pdf?startDate=$startDate&endDate=$endDate',
      fallbackFileName: 'UserCashUps_$userId.pdf',
    );
  }

  Future<String> downloadVehicleCashUpsPdf({
    required int vehicleId,
    required String startDate,
    required String endDate,
  }) async {
    return _downloadFile(
      endpoint:
      '/indrive/CashUps/reports/by-vehicle/$vehicleId/pdf?startDate=$startDate&endDate=$endDate',
      fallbackFileName: 'VehicleCashUps_$vehicleId.pdf',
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