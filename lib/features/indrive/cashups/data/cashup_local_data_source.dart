import 'package:hive/hive.dart';

import 'cashup_model.dart';

class CashUpLocalDataSource {
  static const String boxName = 'cashups_box';
  static const String cashUpsKey = 'cashups';

  final Box box = Hive.box(boxName);

  Future<void> saveCashUps(List<CashUpModel> cashUps) async {
    await box.put(
      cashUpsKey,
      cashUps.map((cashUp) => cashUp.toJson()).toList(),
    );
  }

  List<CashUpModel> getCashUps() {
    final raw = box.get(cashUpsKey);

    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map(
            (item) => Map<String, dynamic>.from(item as Map),
      ),
    );

    return list.map(CashUpModel.fromJson).toList();
  }

  Future<void> clearCashUps() async {
    await box.delete(cashUpsKey);
  }
}