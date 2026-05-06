import 'package:flutter/foundation.dart';

import '../data/expense_event_model.dart';
import '../data/expense_event_repository.dart';

enum ExpenseEventTab {
  active,
  deleted,
}

class ExpenseEventController extends ChangeNotifier {
  final ExpenseEventRepository repository;

  ExpenseEventController({
    required this.repository,
  });

  List<ExpenseEventModel> activeEvents = [];
  List<ExpenseEventModel> deletedEvents = [];

  ExpenseEventTab selectedTab = ExpenseEventTab.active;

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  List<ExpenseEventModel> get currentEvents {
    return selectedTab == ExpenseEventTab.active ? activeEvents : deletedEvents;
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
          ? 'Could not load expense events. Please check your connection.'
          : 'Showing saved expense events. Could not refresh online data.';
      showingCachedData = currentEvents.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  void changeTab(ExpenseEventTab tab) {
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
      activeEvents = await repository.filterByDateRange(start: start, end: end);
      selectedTab = ExpenseEventTab.active;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> addEvent(ExpenseEventModel event) async {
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

  Future<void> updateEvent(ExpenseEventModel event) async {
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

  Future<void> confirmAttendance(int id) async {
    await _runAction(() => repository.confirmAttendance(id));
    activeEvents = await repository.refreshActiveEvents();
  }

  Future<void> deleteEvent(int id) async {
    await _runAction(() => repository.deleteEvent(id));
    activeEvents = await repository.refreshActiveEvents();
    deletedEvents = await repository.refreshDeletedEvents();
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