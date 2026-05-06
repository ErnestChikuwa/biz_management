import '../../../../core/network/api_client.dart';
import 'expense_event_model.dart';

class ExpenseEventRemoteDataSource {
  final ApiClient apiClient;

  ExpenseEventRemoteDataSource({
    required this.apiClient,
  });

  Future<List<ExpenseEventModel>> getAllEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/ExpenseEvents/get-all-expense-events',
    );

    final data = response.data as List;

    return data
        .map((item) => ExpenseEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<ExpenseEventModel>> getDeletedEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/ExpenseEvents/get-deleted-expense-events',
    );

    final data = response.data as List;

    return data
        .map((item) => ExpenseEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<ExpenseEventModel>> getLiveEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/ExpenseEvents/get-live-events',
    );

    final data = response.data as List;

    return data
        .map((item) => ExpenseEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<ExpenseEventModel>> getEventsByDateRange({
    required String startDate,
    required String endDate,
  }) async {
    final response = await apiClient.dio.get(
      '/calendar/ExpenseEvents/get-events-by-date-range',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
      },
    );

    final data = response.data as List;

    return data
        .map((item) => ExpenseEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<ExpenseEventModel> getEventById(int id) async {
    final response = await apiClient.dio.get(
      '/calendar/ExpenseEvents/get-expense-event-by-id/$id',
    );

    return ExpenseEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<ExpenseEventModel> addEvent(ExpenseEventModel event) async {
    final response = await apiClient.dio.post(
      '/calendar/ExpenseEvents/add-expense-event',
      data: event.toCreateUpdateJson(),
    );

    return ExpenseEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<ExpenseEventModel> updateEvent(ExpenseEventModel event) async {
    final response = await apiClient.dio.put(
      '/calendar/ExpenseEvents/update-expense-event/${event.id}',
      data: event.toCreateUpdateJson(),
    );

    return ExpenseEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<void> confirmAttendance(int id) async {
    await apiClient.dio.post(
      '/calendar/ExpenseEvents/confirm-attendance/$id',
    );
  }

  Future<void> deleteEvent({
    required int id,
    String deletedBy = 'System',
  }) async {
    await apiClient.dio.delete(
      '/calendar/ExpenseEvents/delete-expense-event/$id',
      queryParameters: {
        'deletedBy': deletedBy,
      },
    );
  }
}