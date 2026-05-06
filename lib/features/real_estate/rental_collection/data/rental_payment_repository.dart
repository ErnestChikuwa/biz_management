import 'package:connectivity_plus/connectivity_plus.dart';

import 'rental_payment_local_data_source.dart';
import 'rental_payment_model.dart';
import 'rental_payment_remote_data_source.dart';

class RentalPaymentRepository {
  final RentalPaymentRemoteDataSource remote;
  final RentalPaymentLocalDataSource local;

  RentalPaymentRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<RentalPaymentModel> getCachedPayments() => local.getPayments();

  Future<List<RentalPaymentModel>> refreshPayments() async {
    if (!await hasInternet) return local.getPayments();

    final payments = await remote.loadPayments();
    await local.savePayments(payments);

    return payments;
  }

  Future<void> collectPayment(RentalPaymentModel payment) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Recording payment requires internet.');
    }

    await remote.collectPayment(payment);
    await local.savePayments(await remote.loadPayments());
  }

  Future<void> updatePayment(RentalPaymentModel payment) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating payment requires internet.');
    }

    await remote.updatePayment(payment);
    await local.savePayments(await remote.loadPayments());
  }

  Future<void> deletePayment(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Deleting payment requires internet.');
    }

    await remote.deletePayment(id);
    await local.savePayments(await remote.loadPayments());
  }

  Future<void> restorePayment(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Restoring payment requires internet.');
    }

    await remote.restorePayment(id);
    await local.savePayments(await remote.loadPayments());
  }

  Future<List<RentalPaymentModel>> filterByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!await hasInternet) {
      return local.getPayments().where((payment) {
        return !payment.dateOfPayment.isBefore(startDate) &&
            !payment.dateOfPayment.isAfter(endDate);
      }).toList();
    }

    return remote.getByDateRange(startDate: startDate, endDate: endDate);
  }

  Future<void> downloadAllPdf() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadAllPdf();
  }

  Future<void> downloadAllExcel() async {
    if (!await hasInternet) throw Exception('You are offline.');
    await remote.downloadAllExcel();
  }
}