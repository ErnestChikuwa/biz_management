import 'package:hive/hive.dart';

import 'social_event_model.dart';

class SocialEventLocalDataSource {
  static const String boxName = 'social_events_box';
  static const String activeKey = 'active_social_events';
  static const String deletedKey = 'deleted_social_events';

  final Box box = Hive.box(boxName);

  Future<void> saveActiveEvents(List<SocialEventModel> events) async {
    await box.put(activeKey, events.map((e) => e.toJson()).toList());
  }

  Future<void> saveDeletedEvents(List<SocialEventModel> events) async {
    await box.put(deletedKey, events.map((e) => e.toJson()).toList());
  }

  List<SocialEventModel> getActiveEvents() {
    return _read(activeKey);
  }

  List<SocialEventModel> getDeletedEvents() {
    return _read(deletedKey);
  }

  List<SocialEventModel> _read(String key) {
    final raw = box.get(key);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(SocialEventModel.fromJson).toList();
  }
}