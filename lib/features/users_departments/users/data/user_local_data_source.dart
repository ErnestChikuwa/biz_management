import 'package:hive/hive.dart';
import 'user_model.dart';

class UserLocalDataSource {
  static const String boxName = 'users_box';
  static const String usersKey = 'users';

  final Box box = Hive.box(boxName);

  Future<void> saveUsers(List<UserModel> users) async {
    await box.put(usersKey, users.map((u) => u.toJson()).toList());
  }

  List<UserModel> getUsers() {
    final raw = box.get(usersKey);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(UserModel.fromJson).toList();
  }
}