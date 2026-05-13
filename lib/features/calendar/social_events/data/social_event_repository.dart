import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';

import 'social_event_local_data_source.dart';
import 'social_event_model.dart';
import 'social_event_remote_data_source.dart';

class SocialEventRepository {
  final SocialEventRemoteDataSource remote;
  final SocialEventLocalDataSource local;

  SocialEventRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<SocialEventModel> getCachedActiveEvents() {
    return local.getActiveEvents();
  }

  List<SocialEventModel> getCachedDeletedEvents() {
    return local.getDeletedEvents();
  }

  Future<List<SocialEventModel>> refreshActiveEvents() async {
    if (!await hasInternet) return local.getActiveEvents();

    final events = await remote.getAllEvents();
    await local.saveActiveEvents(events);
    return events;
  }

  Future<List<SocialEventModel>> refreshDeletedEvents() async {
    if (!await hasInternet) return local.getDeletedEvents();

    final events = await remote.getDeletedEvents();
    await local.saveDeletedEvents(events);
    return events;
  }

  Future<List<SocialEventModel>> filterByDateRange({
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

    final formatter = DateFormat('MM-dd-yyyy');

    return remote.getEventsByDateRange(
      startDate: formatter.format(start),
      endDate: formatter.format(end),
    );
  }

  Future<void> addEvent(SocialEventModel event) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Creating an event requires internet.');
    }

    await remote.addEvent(event);
    await local.saveActiveEvents(await remote.getAllEvents());
  }

  Future<void> updateEvent(SocialEventModel event) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating an event requires internet.');
    }

    await remote.updateEvent(event);
    await local.saveActiveEvents(await remote.getAllEvents());
  }

  Future<void> deleteEvent(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Deleting an event requires internet.');
    }

    await remote.deleteEvent(id: id);
    await local.saveActiveEvents(await remote.getAllEvents());
    await local.saveDeletedEvents(await remote.getDeletedEvents());
  }
}