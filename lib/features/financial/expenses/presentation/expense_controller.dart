import 'package:flutter/foundation.dart';

import '../data/expense_model.dart';
import '../data/expense_remote_data_source.dart';

class ExpenseController extends ChangeNotifier {
  final ExpenseRemoteDataSource remote;

  ExpenseController({required this.remote});

  List<ExpenseModel> expenses = [];
  List<ExpenseClassification> classificationItems = [];
  List<String> paymentMethods = [];

  bool loading = false;
  bool saving = false;
  String? error;
  String? categoryFilter;

  double get totalAmount {
    return expenses.fold(0, (sum, item) => sum + item.amount);
  }

  List<String> get classifications {
    return classificationItems.map((item) => item.category).toList();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      classificationItems = _uniqueClassifications(
        await remote.loadClassifications(),
      );
      paymentMethods = _uniqueValues(await remote.loadPaymentMethods());
      if (categoryFilter != null && !classifications.contains(categoryFilter)) {
        categoryFilter = null;
      }
      if (categoryFilter != null && categoryFilter!.trim().isNotEmpty) {
        expenses = await remote.loadExpensesByCategory(categoryFilter!.trim());
      } else {
        expenses = await remote.getAllExpenses();
      }
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void setCategoryFilter(String? value) {
    categoryFilter = value == null || value.trim().isEmpty
        ? null
        : value.trim();
    notifyListeners();
  }

  Future<void> saveExpense(ExpenseModel expense) async {
    saving = true;
    notifyListeners();

    try {
      if (expense.id == 0) {
        await remote.captureExpense(expense);
      } else {
        await remote.updateExpense(expense);
      }
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> deleteExpense(int id) async {
    saving = true;
    notifyListeners();

    try {
      await remote.deleteExpense(id);
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> addClassification(String category) async {
    if (category.trim().isEmpty) {
      throw Exception('Category is required.');
    }

    saving = true;
    notifyListeners();

    try {
      await remote.addClassification(category);
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateClassification({
    required int id,
    required String category,
  }) async {
    if (id <= 0) {
      throw Exception('Classification ID is required.');
    }
    if (category.trim().isEmpty) {
      throw Exception('Category is required.');
    }

    saving = true;
    notifyListeners();

    try {
      await remote.updateClassification(id: id, category: category);
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> deleteClassification(int id) async {
    if (id <= 0) {
      throw Exception('Classification ID is required.');
    }

    saving = true;
    notifyListeners();

    try {
      await remote.deleteClassification(id);
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> downloadReport({
    required ExpenseReportScope scope,
    required ExpenseReportFormat format,
    required DateTime startDate,
    required DateTime endDate,
    String? category,
    int? userId,
    int? vehicleId,
    String? paymentMethod,
  }) async {
    if (scope == ExpenseReportScope.category &&
        (category == null || category.trim().isEmpty)) {
      throw Exception('Category is required.');
    }
    if (scope == ExpenseReportScope.user && (userId == null || userId <= 0)) {
      throw Exception('User ID is required.');
    }
    if (scope == ExpenseReportScope.vehicle &&
        (vehicleId == null || vehicleId <= 0)) {
      throw Exception('Vehicle ID is required.');
    }
    if (scope == ExpenseReportScope.paymentMethod &&
        (paymentMethod == null || paymentMethod.trim().isEmpty)) {
      throw Exception('Payment method is required.');
    }

    saving = true;
    notifyListeners();

    try {
      await remote.downloadReport(
        scope: scope,
        format: format,
        startDate: startDate,
        endDate: endDate,
        category: category,
        userId: userId,
        vehicleId: vehicleId,
        paymentMethod: paymentMethod,
      );
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  List<String> _uniqueValues(List<String> values) {
    final seen = <String>{};
    final unique = <String>[];

    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || seen.contains(trimmed)) continue;

      seen.add(trimmed);
      unique.add(trimmed);
    }

    return unique;
  }

  List<ExpenseClassification> _uniqueClassifications(
    List<ExpenseClassification> values,
  ) {
    final seen = <String>{};
    final unique = <ExpenseClassification>[];

    for (final value in values) {
      final trimmed = value.category.trim();
      if (trimmed.isEmpty || seen.contains(trimmed)) continue;

      seen.add(trimmed);
      unique.add(ExpenseClassification(id: value.id, category: trimmed));
    }

    return unique;
  }
}
