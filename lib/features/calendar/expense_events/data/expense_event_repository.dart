import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';

import 'expense_event_local_data_source.dart';
import 'expense_event_model.dart';
import 'expense_event_remote_data_source.dart';

class ExpenseEventRepository {
  final ExpenseEventRemoteDataSource remote;
  final ExpenseEventLocalDataSource local;

  ExpenseEventRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<ExpenseEventModel> getCachedActiveEvents() => local.getActiveEvents();

  List<ExpenseEventModel> getCachedDeletedEvents() => local.getDeletedEvents();

  Future<List<ExpenseEventModel>> refreshActiveEvents() async {
    if (!await hasInternet) return local.getActiveEvents();

    final events = await remote.getAllEvents();
    await local.saveActiveEvents(events);
    return events;
  }

  Future<List<ExpenseEventModel>> refreshDeletedEvents() async {
    if (!await hasInternet) return local.getDeletedEvents();

    final events = await remote.getDeletedEvents();
    await local.saveDeletedEvents(events);
    return events;
  }

  Future<List<ExpenseEventModel>> filterByDateRange({
    required DateTime start,
    required DateTime end,
  }) async {
    if (!await hasInternet) {
      final cached = local.getActiveEvents();

      return cached.where((event) {
        return !event.dateOfEvent.isBefore(start) &&
            !event.dateOfEvent.isAfter(end);
      }).toList();
    }

    final formatter = DateFormat('yyyy-MM-dd');

    return remote.getEventsByDateRange(
      startDate: formatter.format(start),
      endDate: formatter.format(end),
    );
  }

  Future<void> addEvent(ExpenseEventModel event) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Creating an expense event requires internet.');
    }

    await remote.addEvent(event);
    await local.saveActiveEvents(await remote.getAllEvents());
  }

  Future<void> updateEvent(ExpenseEventModel event) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating an expense event requires internet.');
    }

    await remote.updateEvent(event);
    await local.saveActiveEvents(await remote.getAllEvents());
  }

  Future<void> confirmAttendance(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Confirming an expense event requires internet.');
    }

    await remote.confirmAttendance(id);
    await local.saveActiveEvents(await remote.getAllEvents());
  }

  Future<void> deleteEvent(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Deleting an expense event requires internet.');
    }

    await remote.deleteEvent(id: id);
    await local.saveActiveEvents(await remote.getAllEvents());
    await local.saveDeletedEvents(await remote.getDeletedEvents());
  }
}