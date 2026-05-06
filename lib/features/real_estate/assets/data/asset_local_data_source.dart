import 'package:hive/hive.dart';

import 'asset_model.dart';
import 'capital_expenditure_model.dart';

class AssetLocalDataSource {
  static const String boxName = 'real_estate_assets_box';
  static const String assetsKey = 'assets';
  static const String capexKey = 'capital_expenditures';

  final Box box = Hive.box(boxName);

  Future<void> saveAssets(List<AssetModel> assets) async {
    await box.put(
      assetsKey,
      assets.map((asset) => asset.toJson()).toList(),
    );
  }

  Future<void> saveCapitalExpenditures(
      List<CapitalExpenditureModel> expenditures,
      ) async {
    await box.put(
      capexKey,
      expenditures.map((item) => item.toJson()).toList(),
    );
  }

  List<AssetModel> getAssets() {
    final raw = box.get(assetsKey);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(AssetModel.fromJson).toList();
  }

  List<CapitalExpenditureModel> getCapitalExpenditures() {
    final raw = box.get(capexKey);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(CapitalExpenditureModel.fromJson).toList();
  }
}