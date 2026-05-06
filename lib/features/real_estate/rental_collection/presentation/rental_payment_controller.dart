import 'package:flutter/foundation.dart';

import '../data/rental_payment_model.dart';
import '../data/rental_payment_repository.dart';

class RentalPaymentController extends ChangeNotifier {
  final RentalPaymentRepository repository;

  RentalPaymentController({
    required this.repository,
  });

  List<RentalPaymentModel> payments = [];

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  double get totalCollected {
    return payments.fold(0, (sum, payment) => sum + payment.amountPaid);
  }

  double get expectedAmount {
    return payments.fold(0, (sum, payment) => sum + payment.expectedAmount);
  }

  double get totalVariance {
    return payments.fold(0, (sum, payment) => sum + payment.shortfallExcess);
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    payments = repository.getCachedPayments();
    showingCachedData = payments.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      payments = await repository.refreshPayments();
      showingCachedData = false;
    } catch (_) {
      error = payments.isEmpty
          ? 'Could not load rental payments. Please check your connection.'
          : 'Showing saved rental payments. Could not refresh online data.';
      showingCachedData = payments.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> collectPayment(RentalPaymentModel payment) async {
    saving = true;
    notifyListeners();

    try {
      await repository.collectPayment(payment);
      payments = await repository.refreshPayments();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updatePayment(RentalPaymentModel payment) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updatePayment(payment);
      payments = await repository.refreshPayments();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> deletePayment(int id) async {
    await _runAction(() => repository.deletePayment(id));
    payments = await repository.refreshPayments();
  }

  Future<void> restorePayment(int id) async {
    await _runAction(() => repository.restorePayment(id));
    payments = await repository.refreshPayments();
  }

  Future<void> filterByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    loading = true;
    notifyListeners();

    try {
      payments = await repository.filterByDateRange(
        startDate: startDate,
        endDate: endDate,
      );
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> downloadAllPdf() async {
    await _runAction(repository.downloadAllPdf);
  }

  Future<void> downloadAllExcel() async {
    await _runAction(repository.downloadAllExcel);
  }

  Future<void> _runAction(Future<void> Function() action) async {
    actionLoading = true;
    notifyListeners();

    try {
      await action();
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }
}