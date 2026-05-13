import 'package:flutter/foundation.dart';

import '../data/income_event_model.dart';
import '../data/income_event_repository.dart';

enum IncomeEventTab {
  active,
  deleted,
}

class IncomeEventController extends ChangeNotifier {
  final IncomeEventRepository repository;

  IncomeEventController({
    required this.repository,
  });

  List<IncomeEventModel> activeEvents = [];
  List<IncomeEventModel> deletedEvents = [];

  IncomeEventTab selectedTab = IncomeEventTab.active;

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  List<IncomeEventModel> get currentEvents {
    return selectedTab == IncomeEventTab.active ? activeEvents : deletedEvents;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    activeEvents = repository.getCachedActiveEvents();
    deletedEvents = repository.getCachedDeletedEvents();
    showingCachedData = activeEvents.isNotEmpty || deletedEvents.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      activeEvents = await repository.refreshActiveEvents();
      deletedEvents = await repository.refreshDeletedEvents();

      showingCachedData = false;
    } catch (_) {
      error = currentEvents.isEmpty
          ? 'Could not load income events. Please check your connection.'
          : 'Showing saved income events. Could not refresh online data.';
      showingCachedData = currentEvents.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  void changeTab(IncomeEventTab tab) {
    selectedTab = tab;
    notifyListeners();
  }

  Future<void> filterByDateRange({
    required DateTime start,
    required DateTime end,
  }) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      activeEvents = await repository.filterByDateRange(
        start: start,
        end: end,
      );
      selectedTab = IncomeEventTab.active;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> addEvent(IncomeEventModel event) async {
    saving = true;
    notifyListeners();

    try {
      await repository.addEvent(event);
      activeEvents = await repository.refreshActiveEvents();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateEvent(IncomeEventModel event) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateEvent(event);
      activeEvents = await repository.refreshActiveEvents();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> deleteEvent(int id) async {
    await _runAction(() => repository.deleteEvent(id));
    activeEvents = await repository.refreshActiveEvents();
    deletedEvents = await repository.refreshDeletedEvents();
  }

  Future<void> confirmAttendance(int id) async {
    await _runAction(() => repository.confirmAttendance(id));
    activeEvents = await repository.refreshActiveEvents();
  }

  Future<void> _runAction(Future<void> Function() action) async {
    actionLoading = true;
    notifyListeners();

    try {
      await action();
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }
}