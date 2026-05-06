import 'package:flutter/foundation.dart';

import '../data/asset_model.dart';
import '../data/asset_repository.dart';
import '../data/capital_expenditure_model.dart';

enum RealEstateAssetTab {
  assets,
  capitalExpenditures,
}

class AssetController extends ChangeNotifier {
  final AssetRepository repository;

  AssetController({
    required this.repository,
  });

  List<AssetModel> assets = [];
  List<CapitalExpenditureModel> capitalExpenditures = [];

  RealEstateAssetTab selectedTab = RealEstateAssetTab.assets;

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  double get totalAssetsValue {
    return assets.fold(0, (sum, asset) => sum + asset.valueAtStart);
  }

  double get expectedMonthlyIncome {
    return assets.fold(0, (sum, asset) => sum + asset.expectedMonthlyIncome);
  }

  double get totalCapitalExpenditure {
    return capitalExpenditures.fold(0, (sum, item) => sum + item.amount);
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    assets = repository.getCachedAssets();
    capitalExpenditures = repository.getCachedCapitalExpenditures();
    showingCachedData = assets.isNotEmpty || capitalExpenditures.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      assets = await repository.refreshAssets();
      capitalExpenditures = await repository.refreshCapitalExpenditures();

      showingCachedData = false;
    } catch (_) {
      error = assets.isEmpty && capitalExpenditures.isEmpty
          ? 'Could not load real estate assets. Please check your connection.'
          : 'Showing saved real estate data. Could not refresh online data.';
      showingCachedData = assets.isNotEmpty || capitalExpenditures.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  void changeTab(RealEstateAssetTab tab) {
    selectedTab = tab;
    notifyListeners();
  }

  Future<void> captureAsset(AssetModel asset) async {
    saving = true;
    notifyListeners();

    try {
      await repository.captureAsset(asset);
      assets = await repository.refreshAssets();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateAsset(AssetModel asset) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateAsset(asset);
      assets = await repository.refreshAssets();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> captureCapitalExpenditure(
      CapitalExpenditureModel expenditure,
      ) async {
    saving = true;
    notifyListeners();

    try {
      await repository.captureCapitalExpenditure(expenditure);
      capitalExpenditures = await repository.refreshCapitalExpenditures();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateCapitalExpenditure(
      CapitalExpenditureModel expenditure,
      ) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateCapitalExpenditure(expenditure);
      capitalExpenditures = await repository.refreshCapitalExpenditures();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> deleteCapitalExpenditure(int id) async {
    await _runAction(() => repository.deleteCapitalExpenditure(id));
    capitalExpenditures = await repository.refreshCapitalExpenditures();
  }

  Future<void> downloadAssetsPdf() async {
    await _runAction(repository.downloadAssetsPdf);
  }

  Future<void> downloadAssetsExcel() async {
    await _runAction(repository.downloadAssetsExcel);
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