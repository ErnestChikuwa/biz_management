import 'package:flutter/foundation.dart';

import '../data/social_event_model.dart';
import '../data/social_event_repository.dart';

enum SocialEventTab {
  active,
  deleted,
}

class SocialEventController extends ChangeNotifier {
  final SocialEventRepository repository;

  SocialEventController({
    required this.repository,
  });

  List<SocialEventModel> activeEvents = [];
  List<SocialEventModel> deletedEvents = [];

  SocialEventTab selectedTab = SocialEventTab.active;

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  List<SocialEventModel> get currentEvents {
    return selectedTab == SocialEventTab.active ? activeEvents : deletedEvents;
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
          ? 'Could not load social events. Please check your connection.'
          : 'Showing saved social events. Could not refresh online data.';
      showingCachedData = currentEvents.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  void changeTab(SocialEventTab tab) {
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
      selectedTab = SocialEventTab.active;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> addEvent(SocialEventModel event) async {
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

  Future<void> updateEvent(SocialEventModel event) async {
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
    actionLoading = true;
    notifyListeners();

    try {
      await repository.deleteEvent(id);
      activeEvents = await repository.refreshActiveEvents();
      deletedEvents = await repository.refreshDeletedEvents();
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }
}