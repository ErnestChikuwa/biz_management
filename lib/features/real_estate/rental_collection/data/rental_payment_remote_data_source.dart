import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_client.dart';
import 'rental_payment_model.dart';

class RentalPaymentRemoteDataSource {
  final ApiClient apiClient;

  RentalPaymentRemoteDataSource({
    required this.apiClient,
  });

  Future<List<RentalPaymentModel>> loadPayments() async {
    final response = await apiClient.dio.get(
      '/realestate/get-all-rental-payments',
    );

    final data = response.data as List;

    return data
        .map((item) => RentalPaymentModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> collectPayment(RentalPaymentModel payment) async {
    await apiClient.dio.post(
      '/realestate/collect-rental-payment',
      data: payment.toCreateJson(),
    );
  }

  Future<void> updatePayment(RentalPaymentModel payment) async {
    await apiClient.dio.put(
      '/realestate/update-rental-payment/${payment.id}',
      data: payment.toUpdateJson(),
    );
  }

  Future<void> deletePayment(int id) async {
    await apiClient.dio.delete('/realestate/delete-rental-payment/$id');
  }

  Future<void> restorePayment(int id) async {
    await apiClient.dio.post('/realestate/restore-deleted-rental-payment/$id');
  }

  Future<List<RentalPaymentModel>> getByAsset(int assetId) async {
    final response = await apiClient.dio.get(
      '/realestate/get-rental-payments-by-asset/$assetId',
    );

    final data = response.data as List;

    return data
        .map((item) => RentalPaymentModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<RentalPaymentModel>> getByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final response = await apiClient.dio.get(
      '/realestate/get-rental-payments-by-date-range',
      queryParameters: {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
      },
    );

    final data = response.data as List;

    return data
        .map((item) => RentalPaymentModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<String> downloadAllPdf() {
    return _downloadFile(
      endpoint: '/realestate/generate-all-rental-payments-pdf-report',
      fallbackFileName: 'all-rentals.pdf',
    );
  }

  Future<String> downloadAllExcel() {
    return _downloadFile(
      endpoint: '/realestate/generate-all-rental-payments-excel-report',
      fallbackFileName: 'all-rentals.xlsx',
    );
  }

  Future<String> downloadAssetPdf(int assetId) {
    return _downloadFile(
      endpoint: '/realestate/generate-asset-rental-payments-pdf-report/$assetId',
      fallbackFileName: 'asset-rentals-$assetId.pdf',
    );
  }

  Future<String> downloadAssetExcel(int assetId) {
    return _downloadFile(
      endpoint: '/realestate/generate-asset-rental-payments-excel-report/$assetId',
      fallbackFileName: 'asset-rentals-$assetId.xlsx',
    );
  }

  Future<String> downloadDateRangePdf({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _downloadFile(
      endpoint:
      '/realestate/generate-date-range-rental-payments-pdf-report'
          '?startDate=${Uri.encodeComponent(startDate.toIso8601String())}'
          '&endDate=${Uri.encodeComponent(endDate.toIso8601String())}',
      fallbackFileName: 'rental-date-range.pdf',
    );
  }

  Future<String> downloadDateRangeExcel({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _downloadFile(
      endpoint:
      '/realestate/generate-date-range-rental-payments-excel-report'
          '?startDate=${Uri.encodeComponent(startDate.toIso8601String())}'
          '&endDate=${Uri.encodeComponent(endDate.toIso8601String())}',
      fallbackFileName: 'rental-date-range.xlsx',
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

    return Uri.decodeFull(match.group(1)!.replaceAll('"', '').trim());
  }
}