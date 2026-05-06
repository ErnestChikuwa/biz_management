import 'package:connectivity_plus/connectivity_plus.dart';

import 'asset_local_data_source.dart';
import 'asset_model.dart';
import 'asset_remote_data_source.dart';
import 'capital_expenditure_model.dart';

class AssetRepository {
  final AssetRemoteDataSource remote;
  final AssetLocalDataSource local;

  AssetRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<AssetModel> getCachedAssets() => local.getAssets();

  List<CapitalExpenditureModel> getCachedCapitalExpenditures() {
    return local.getCapitalExpenditures();
  }

  Future<List<AssetModel>> refreshAssets() async {
    if (!await hasInternet) return local.getAssets();

    final assets = await remote.loadAssets();
    await local.saveAssets(assets);

    return assets;
  }

  Future<List<CapitalExpenditureModel>> refreshCapitalExpenditures() async {
    if (!await hasInternet) return local.getCapitalExpenditures();

    final expenditures = await remote.loadCapitalExpenditures();
    await local.saveCapitalExpenditures(expenditures);

    return expenditures;
  }

  Future<void> captureAsset(AssetModel asset) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Capturing an asset requires internet.');
    }

    await remote.captureAsset(asset);
    await local.saveAssets(await remote.loadAssets());
  }

  Future<void> updateAsset(AssetModel asset) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating an asset requires internet.');
    }

    await remote.updateAsset(asset);
    await local.saveAssets(await remote.loadAssets());
  }

  Future<void> captureCapitalExpenditure(
      CapitalExpenditureModel expenditure,
      ) async {
    if (!await hasInternet) {
      throw Exception(
        'You are offline. Capturing capital expenditure requires internet.',
      );
    }

    await remote.captureCapitalExpenditure(expenditure);
    await local.saveCapitalExpenditures(await remote.loadCapitalExpenditures());
  }

  Future<void> updateCapitalExpenditure(
      CapitalExpenditureModel expenditure,
      ) async {
    if (!await hasInternet) {
      throw Exception(
        'You are offline. Updating capital expenditure requires internet.',
      );
    }

    await remote.updateCapitalExpenditure(expenditure);
    await local.saveCapitalExpenditures(await remote.loadCapitalExpenditures());
  }

  Future<void> deleteCapitalExpenditure(int id) async {
    if (!await hasInternet) {
      throw Exception(
        'You are offline. Deleting capital expenditure requires internet.',
      );
    }

    await remote.deleteCapitalExpenditure(id);
    await local.saveCapitalExpenditures(await remote.loadCapitalExpenditures());
  }

  Future<void> downloadAssetsPdf() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadAssetsPdf();
  }

  Future<void> downloadAssetsExcel() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadAssetsExcel();
  }

  Future<void> downloadCapitalExpenditurePdf({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!await hasInternet) throw Exception('You are offline.');

    await remote.downloadCapitalExpenditurePdf(
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<void> downloadCapitalExpenditureExcel({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!await hasInternet) throw Exception('You are offline.');

    await remote.downloadCapitalExpenditureExcel(
      startDate: startDate,
      endDate: endDate,
    );
  }
}