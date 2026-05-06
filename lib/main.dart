import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/indrive/vehicles/presentation/vehicle_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  await Hive.initFlutter();
  await Hive.openBox('vehicles_box');
  await Hive.openBox('departments_box');
  await Hive.openBox('users_box');
  await Hive.openBox('drivers_box');
  await Hive.openBox('cashups_box');
  await Hive.openBox('products_box');
  await Hive.openBox('social_events_box');
  await Hive.openBox('income_events_box');
  await Hive.openBox('expense_events_box');
  await Hive.openBox('real_estate_assets_box');
  await Hive.openBox('real_estate_tenants_box');
  await Hive.openBox('rental_payments_box');

  final authController = AuthController();
  await authController.init();

  runApp(
    ChangeNotifierProvider.value(
      value: authController,
      child: const BizManagerApp(),
    ),
  );
}