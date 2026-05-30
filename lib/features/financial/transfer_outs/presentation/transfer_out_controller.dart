import 'package:flutter/foundation.dart';

import '../data/transfer_out_model.dart';
import '../data/transfer_out_remote_data_source.dart';

class TransferOutController extends ChangeNotifier {
  final TransferOutRemoteDataSource remote;

  TransferOutController({required this.remote});

  List<TransferOutModel> transferOuts = [];
  List<TransferOutModel> deletedTransferOuts = [];

  bool loading = false;
  bool saving = false;
  String? error;
  String? domainFilter;
  DateTime? startDate;
  DateTime? endDate;

  double get totalAmount {
    return transferOuts.fold(0, (sum, item) => sum + item.amount);
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      if (startDate != null || endDate != null) {
        if (startDate == null || endDate == null) {
          throw Exception('Select both a start date and an end date.');
        }
        transferOuts = await remote.getByDateRange(
          startDate: startDate!,
          endDate: endDate!,
          domain: domainFilter,
        );
      } else if (domainFilter != null && domainFilter!.trim().isNotEmpty) {
        transferOuts = await remote.getByDomain(domainFilter!.trim());
      } else {
        transferOuts = await remote.loadTransferOuts();
      }
      deletedTransferOuts = await remote.getDeleted(domain: domainFilter);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void setDomainFilter(String value) {
    domainFilter = value.trim().isEmpty ? null : value.trim();
    notifyListeners();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    startDate = start;
    endDate = end;
    notifyListeners();
  }

  Future<TransferOutModel> getTransferOut(int id) {
    return remote.getTransferOut(id);
  }

  Future<void> save(TransferOutModel transferOut) async {
    saving = true;
    notifyListeners();

    try {
      if (transferOut.id == 0) {
        await remote.addTransferOut(transferOut);
      } else {
        await remote.updateTransferOut(transferOut);
      }
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> deleteTransferOut(int id, String deletedBy) async {
    saving = true;
    notifyListeners();

    try {
      await remote.deleteTransferOut(id: id, deletedBy: deletedBy);
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> restoreTransferOut(int id) async {
    saving = true;
    notifyListeners();

    try {
      await remote.restoreTransferOut(id);
      await load();
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
