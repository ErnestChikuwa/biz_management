import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_client.dart';
import 'asset_model.dart';
import 'capital_expenditure_model.dart';

class AssetRemoteDataSource {
  final ApiClient apiClient;

  AssetRemoteDataSource({
    required this.apiClient,
  });

  Future<List<AssetModel>> loadAssets() async {
    final response = await apiClient.dio.get(
      '/realestate/AssetManagement/load-assets',
    );

    final data = response.data as List;

    return data
        .map((item) => AssetModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> captureAsset(AssetModel asset) async {
    await apiClient.dio.post(
      '/realestate/AssetManagement/capture-asset',
      data: asset.toCreateUpdateJson(),
    );
  }

  Future<void> updateAsset(AssetModel asset) async {
    await apiClient.dio.put(
      '/realestate/AssetManagement/update-asset/${asset.id}',
      data: asset.toCreateUpdateJson(),
    );
  }

  Future<List<CapitalExpenditureModel>> loadCapitalExpenditures() async {
    final response = await apiClient.dio.get(
      '/realestate/AssetManagement/load-capital-expenditures',
    );

    final data = response.data as List;

    return data
        .map(
          (item) => CapitalExpenditureModel.fromJson(
        Map<String, dynamic>.from(item),
      ),
    )
        .toList();
  }

  Future<void> captureCapitalExpenditure(
      CapitalExpenditureModel expenditure,
      ) async {
    await apiClient.dio.post(
      '/realestate/AssetManagement/capture-capital-expenditure',
      data: expenditure.toCreateUpdateJson(),
    );
  }

  Future<void> updateCapitalExpenditure(
      CapitalExpenditureModel expenditure,
      ) async {
    await apiClient.dio.put(
      '/realestate/AssetManagement/update-capital-expenditure/${expenditure.id}',
      data: expenditure.toCreateUpdateJson(),
    );
  }

  Future<void> deleteCapitalExpenditure(int id) async {
    await apiClient.dio.delete(
      '/realestate/AssetManagement/delete-capital-expenditure/$id',
    );
  }

  Future<String> downloadAssetsPdf() async {
    return _downloadFile(
      endpoint: '/realestate/AssetManagement/download-assets-report-pdf',
      fallbackFileName: 'AssetsReport.pdf',
    );
  }

  Future<String> downloadAssetsExcel() async {
    return _downloadFile(
      endpoint: '/realestate/AssetManagement/download-assets-report-excel',
      fallbackFileName: 'AssetsReport.xlsx',
    );
  }

  Future<String> downloadCapitalExpenditurePdf({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    return _downloadFile(
      endpoint:
      '/realestate/AssetManagement/download-capital-expenditure-report-pdf'
          '?startDate=${Uri.encodeComponent(startDate.toIso8601String())}'
          '&endDate=${Uri.encodeComponent(endDate.toIso8601String())}',
      fallbackFileName: 'CapitalExpenditureReport.pdf',
    );
  }

  Future<String> downloadCapitalExpenditureExcel({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    return _downloadFile(
      endpoint:
      '/realestate/AssetManagement/download-capital-expenditure-report-excel'
          '?startDate=${Uri.encodeComponent(startDate.toIso8601String())}'
          '&endDate=${Uri.encodeComponent(endDate.toIso8601String())}',
      fallbackFileName: 'CapitalExpenditureReport.xlsx',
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