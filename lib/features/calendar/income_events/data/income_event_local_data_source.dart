import 'package:hive/hive.dart';

import 'income_event_model.dart';

class IncomeEventLocalDataSource {
  static const String boxName = 'income_events_box';
  static const String activeKey = 'active_income_events';
  static const String deletedKey = 'deleted_income_events';

  final Box box = Hive.box(boxName);

  Future<void> saveActiveEvents(List<IncomeEventModel> events) async {
    await box.put(activeKey, events.map((e) => e.toJson()).toList());
  }

  Future<void> saveDeletedEvents(List<IncomeEventModel> events) async {
    await box.put(deletedKey, events.map((e) => e.toJson()).toList());
  }

  List<IncomeEventModel> getActiveEvents() => _read(activeKey);

  List<IncomeEventModel> getDeletedEvents() => _read(deletedKey);

  List<IncomeEventModel> _read(String key) {
    final raw = box.get(key);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(IncomeEventModel.fromJson).toList();
  }
}