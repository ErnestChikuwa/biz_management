import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';

import 'income_event_local_data_source.dart';
import 'income_event_model.dart';
import 'income_event_remote_data_source.dart';

class IncomeEventRepository {
  final IncomeEventRemoteDataSource remote;
  final IncomeEventLocalDataSource local;

  IncomeEventRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<IncomeEventModel> getCachedActiveEvents() => local.getActiveEvents();

  List<IncomeEventModel> getCachedDeletedEvents() => local.getDeletedEvents();

  Future<List<IncomeEventModel>> refreshActiveEvents() async {
    if (!await hasInternet) return local.getActiveEvents();

    final events = await remote.getAllEvents();
    await local.saveActiveEvents(events);
    return events;
  }

  Future<List<IncomeEventModel>> refreshDeletedEvents() async {
    if (!await hasInternet) return local.getDeletedEvents();

    final events = await remote.getDeletedEvents();
    await local.saveDeletedEvents(events);
    return events;
  }

  Future<List<IncomeEventModel>> filterByDateRange({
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

  Future<void> addEvent(IncomeEventModel event) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Creating an income event requires internet.');
    }

    await remote.addEvent(event);
    await local.saveActiveEvents(await remote.getAllEvents());
  }

  Future<void> updateEvent(IncomeEventModel event) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating an income event requires internet.');
    }

    await remote.updateEvent(event);
    await local.saveActiveEvents(await remote.getAllEvents());
  }

  Future<void> deleteEvent(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Deleting an income event requires internet.');
    }

    await remote.deleteEvent(id: id);
    await local.saveActiveEvents(await remote.getAllEvents());
    await local.saveDeletedEvents(await remote.getDeletedEvents());
  }

  Future<void> confirmAttendance(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Confirming an income event requires internet.');
    }

    await remote.confirmAttendance(id);
    await local.saveActiveEvents(await remote.getAllEvents());
  }
}