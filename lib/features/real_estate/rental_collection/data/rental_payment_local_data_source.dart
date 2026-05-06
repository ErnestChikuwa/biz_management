import 'package:hive/hive.dart';

import 'rental_payment_model.dart';

class RentalPaymentLocalDataSource {
  static const String boxName = 'rental_payments_box';
  static const String paymentsKey = 'payments';

  final Box box = Hive.box(boxName);

  Future<void> savePayments(List<RentalPaymentModel> payments) async {
    await box.put(
      paymentsKey,
      payments.map((payment) => payment.toJson()).toList(),
    );
  }

  List<RentalPaymentModel> getPayments() {
    final raw = box.get(paymentsKey);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(RentalPaymentModel.fromJson).toList();
  }
}