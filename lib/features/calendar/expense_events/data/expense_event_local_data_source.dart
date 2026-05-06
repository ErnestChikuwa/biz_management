import 'package:hive/hive.dart';
import 'expense_event_model.dart';

class ExpenseEventLocalDataSource {
  static const String boxName = 'expense_events_box';
  static const String activeKey = 'active_expense_events';
  static const String deletedKey = 'deleted_expense_events';

  final Box box = Hive.box(boxName);

  Future<void> saveActiveEvents(List<ExpenseEventModel> events) async {
    await box.put(activeKey, events.map((e) => e.toJson()).toList());
  }

  Future<void> saveDeletedEvents(List<ExpenseEventModel> events) async {
    await box.put(deletedKey, events.map((e) => e.toJson()).toList());
  }

  List<ExpenseEventModel> getActiveEvents() => _read(activeKey);

  List<ExpenseEventModel> getDeletedEvents() => _read(deletedKey);

  List<ExpenseEventModel> _read(String key) {
    final raw = box.get(key);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(ExpenseEventModel.fromJson).toList();
  }
}