import 'package:flutter/foundation.dart';

import '../data/cashup_model.dart';
import '../data/cashup_repository.dart';

class CashUpController extends ChangeNotifier {
  final CashUpRepository repository;

  CashUpController({
    required this.repository,
  });

  List<CashUpModel> cashUps = [];

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    cashUps = repository.getCachedCashUps();
    showingCachedData = cashUps.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      cashUps = await repository.refreshCashUps();
      showingCachedData = false;
    } catch (_) {
      error = cashUps.isEmpty
          ? 'Could not load cash ups. Please check your connection.'
          : 'Showing saved cash ups. Could not refresh online data.';
      showingCachedData = cashUps.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> addCashUp(CashUpModel cashUp) async {
    saving = true;
    notifyListeners();

    try {
      await repository.addCashUp(cashUp);
      cashUps = await repository.refreshCashUps();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateCashUp(CashUpModel cashUp) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateCashUp(cashUp);
      cashUps = await repository.refreshCashUps();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> requestReversal(int id) async {
    await _runAction(() => repository.requestReversal(id));
  }

  Future<void> approveReversal(int id) async {
    await _runAction(() => repository.approveReversal(id));
  }

  Future<void> downloadAllPdf(String startDate, String endDate) async {
    await _runAction(() => repository.downloadAllPdf(startDate, endDate));
  }

  Future<void> downloadAllExcel(String startDate, String endDate) async {
    await _runAction(() => repository.downloadAllExcel(startDate, endDate));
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