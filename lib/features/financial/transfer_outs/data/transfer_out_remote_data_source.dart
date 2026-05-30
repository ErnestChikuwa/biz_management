import '../../../../core/network/api_client.dart';
import 'transfer_out_model.dart';

class TransferOutRemoteDataSource {
  final ApiClient apiClient;

  TransferOutRemoteDataSource({required this.apiClient});

  Future<List<TransferOutModel>> loadTransferOuts() async {
    final response = await apiClient.dio.get(
      '/universal/TransferOut/get-all-transfer-outs',
    );
    return _parseList(response.data);
  }

  Future<TransferOutModel> getTransferOut(int id) async {
    final response = await apiClient.dio.get(
      '/universal/TransferOut/get-transfer-out/$id',
    );
    return TransferOutModel.fromJson(Map<String, dynamic>.from(response.data));
  }

  Future<List<TransferOutModel>> getByDomain(String domain) async {
    final response = await apiClient.dio.get(
      '/universal/TransferOut/get-transfer-outs-by-domain/$domain',
    );
    return _parseList(response.data);
  }

  Future<List<TransferOutModel>> getByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? domain,
  }) async {
    final response = await apiClient.dio.get(
      '/universal/TransferOut/get-transfer-outs-by-date-range',
      queryParameters: {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        if (domain != null && domain.trim().isNotEmpty) 'domain': domain,
      },
    );
    return _parseList(response.data);
  }

  Future<List<TransferOutModel>> getDeleted({String? domain}) async {
    final response = await apiClient.dio.get(
      '/universal/TransferOut/get-deleted-transfer-outs',
      queryParameters: {
        if (domain != null && domain.trim().isNotEmpty) 'domain': domain,
      },
    );
    return _parseList(response.data);
  }

  Future<void> addTransferOut(TransferOutModel transferOut) async {
    await apiClient.dio.post(
      '/universal/TransferOut/add-transfer-out',
      data: transferOut.toCreateJson(),
    );
  }

  Future<void> updateTransferOut(TransferOutModel transferOut) async {
    await apiClient.dio.put(
      '/universal/TransferOut/update-transfer-out/${transferOut.id}',
      data: transferOut.toUpdateJson(),
    );
  }

  Future<void> deleteTransferOut({
    required int id,
    required String deletedBy,
  }) async {
    await apiClient.dio.post(
      '/universal/TransferOut/delete-transfer-out/$id',
      queryParameters: {'deletedBy': deletedBy},
    );
  }

  Future<void> restoreTransferOut(int id) async {
    await apiClient.dio.post('/universal/TransferOut/restore-transfer-out/$id');
  }

  List<TransferOutModel> _parseList(Object? data) {
    return (data as List)
        .map(
          (item) => TransferOutModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }
}
