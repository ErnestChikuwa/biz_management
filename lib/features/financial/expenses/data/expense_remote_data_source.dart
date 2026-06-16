import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_client.dart';
import 'expense_model.dart';

enum ExpenseReportFormat { pdf, excel }

enum ExpenseReportScope { all, category, user, vehicle, paymentMethod }

class ExpenseClassification {
  final int id;
  final String category;

  const ExpenseClassification({required this.id, required this.category});

  factory ExpenseClassification.fromJson(Object? json, {int fallbackId = 0}) {
    if (json is String) {
      return ExpenseClassification(id: fallbackId, category: json);
    }

    if (json is! Map) {
      return ExpenseClassification(id: fallbackId, category: json.toString());
    }

    final data = Map<String, dynamic>.from(json);

    return ExpenseClassification(
      id:
          int.tryParse(
            (data['id'] ??
                    data['classificationId'] ??
                    data['expenseClassificationId'] ??
                    data['expenseCategoryId'] ??
                    fallbackId)
                .toString(),
          ) ??
          fallbackId,
      category:
          (data['category'] ?? data['name'] ?? data['classification'] ?? '')
              .toString(),
    );
  }
}

class ExpenseRemoteDataSource {
  final ApiClient apiClient;

  ExpenseRemoteDataSource({required this.apiClient});

  Future<void> addClassification(String category) async {
    await apiClient.dio.post(
      '/universal/Expenses/add-classifications',
      data: {'category': category},
    );
  }

  Future<List<ExpenseClassification>> loadClassifications() async {
    final response = await apiClient.dio.get(
      '/universal/Expenses/load-classifications',
    );

    final data = response.data as List;

    return [
      for (var i = 0; i < data.length; i++)
        ExpenseClassification.fromJson(data[i], fallbackId: i + 1),
    ];
  }

  Future<void> updateClassification({
    required int id,
    required String category,
  }) async {
    await apiClient.dio.post(
      '/universal/Expenses/update-classifications/$id',
      data: {'category': category},
    );
  }

  Future<void> deleteClassification(int id) async {
    await apiClient.dio.post('/universal/Expenses/classifications/$id');
  }

  Future<List<ExpenseModel>> loadExpensesByCategory(String category) async {
    final response = await apiClient.dio.get(
      '/universal/Expenses/load-expenses-by-category/'
      '${Uri.encodeComponent(category)}',
    );

    return _parseExpenses(response.data);
  }

  Future<void> captureExpense(ExpenseModel expense) async {
    await apiClient.dio.post(
      '/universal/Expenses/capture-expense',
      data: expense.toCreateJson(),
    );
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    await apiClient.dio.put(
      '/universal/Expenses/update-expense/${expense.id}',
      data: expense.toUpdateJson(),
    );
  }

  Future<List<ExpenseModel>> getAllExpenses() async {
    final response = await apiClient.dio.get(
      '/universal/Expenses/get-all-expenses',
    );

    return _parseExpenses(response.data);
  }

  Future<void> deleteExpense(int id) async {
    await apiClient.dio.post('/universal/Expenses/delete-expense/$id');
  }

  Future<List<String>> loadPaymentMethods() async {
    final response = await apiClient.dio.get(
      '/universal/Expenses/load-payment-methods',
    );

    return (response.data as List).map((item) => item.toString()).toList();
  }

  Future<String> downloadReport({
    required ExpenseReportScope scope,
    required ExpenseReportFormat format,
    required DateTime startDate,
    required DateTime endDate,
    String? category,
    int? userId,
    int? vehicleId,
    String? paymentMethod,
  }) async {
    final fileExtension = format == ExpenseReportFormat.pdf ? 'pdf' : 'xlsx';
    final formatPath = format == ExpenseReportFormat.pdf ? 'pdf' : 'excel';

    final endpoint = switch (scope) {
      ExpenseReportScope.all =>
        '/universal/Expenses/download-reports/all/$formatPath',
      ExpenseReportScope.category =>
        '/universal/Expenses/download-reports/by-category/'
            '${Uri.encodeComponent(category ?? '')}/$formatPath',
      ExpenseReportScope.user =>
        '/universal/Expenses/download-reports/by-user/$userId/$formatPath',
      ExpenseReportScope.vehicle =>
        '/universal/Expenses/download-reports/by-vehicle/$vehicleId/$formatPath',
      ExpenseReportScope.paymentMethod =>
        '/universal/Expenses/download-reports/by-payment-method/'
            '${Uri.encodeComponent(paymentMethod ?? '')}/$formatPath',
    };

    return _downloadFile(
      endpoint: endpoint,
      queryParameters: {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
      },
      fallbackFileName: 'Expenses_${scope.name}.$fileExtension',
    );
  }

  List<ExpenseModel> _parseExpenses(Object? data) {
    return (data as List)
        .map((item) => ExpenseModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<String> _downloadFile({
    required String endpoint,
    required Map<String, dynamic> queryParameters,
    required String fallbackFileName,
  }) async {
    final directory = await getApplicationDocumentsDirectory();

    final response = await apiClient.dio.get(
      endpoint,
      queryParameters: queryParameters,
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
