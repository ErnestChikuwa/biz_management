import 'package:connectivity_plus/connectivity_plus.dart';

import 'cashup_local_data_source.dart';
import 'cashup_model.dart';
import 'cashup_remote_data_source.dart';

class CashUpRepository {
  final CashUpRemoteDataSource remote;
  final CashUpLocalDataSource local;

  CashUpRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<CashUpModel> getCachedCashUps() {
    return local.getCashUps();
  }

  Future<List<CashUpModel>> refreshCashUps() async {
    final online = await hasInternet;

    if (!online) {
      return local.getCashUps();
    }

    final cashUps = await remote.loadCashUps();
    await local.saveCashUps(cashUps);

    return cashUps;
  }

  Future<void> addCashUp(CashUpModel cashUp) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Recording a cash up requires internet.');
    }

    await remote.addCashUp(cashUp);
    await local.saveCashUps(await remote.loadCashUps());
  }

  Future<void> updateCashUp(CashUpModel cashUp) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating a cash up requires internet.');
    }

    await remote.updateCashUp(cashUp);
    await local.saveCashUps(await remote.loadCashUps());
  }

  Future<void> requestReversal(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Requesting reversal requires internet.');
    }

    await remote.requestReversal(id);
    await local.saveCashUps(await remote.loadCashUps());
  }

  Future<void> approveReversal(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Approving reversal requires internet.');
    }

    await remote.approveReversal(id);
    await local.saveCashUps(await remote.loadCashUps());
  }

  Future<String> downloadAllPdf(String startDate, String endDate) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Downloading reports requires internet.');
    }

    return remote.downloadAllCashUpsPdf(
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<String> downloadAllExcel(String startDate, String endDate) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Downloading reports requires internet.');
    }

    return remote.downloadAllCashUpsExcel(
      startDate: startDate,
      endDate: endDate,
    );
  }
}