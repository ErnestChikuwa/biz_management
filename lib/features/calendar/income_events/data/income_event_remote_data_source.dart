import '../../../../core/network/api_client.dart';
import 'income_event_model.dart';

class IncomeEventRemoteDataSource {
  final ApiClient apiClient;

  IncomeEventRemoteDataSource({
    required this.apiClient,
  });

  Future<List<IncomeEventModel>> getAllEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/IncomeEvents/get-all-income-events',
    );

    final data = response.data as List;

    return data
        .map((item) => IncomeEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<IncomeEventModel>> getDeletedEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/IncomeEvents/get-deleted-income-events',
    );

    final data = response.data as List;

    return data
        .map((item) => IncomeEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<IncomeEventModel>> getLiveEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/IncomeEvents/get-live-events',
    );

    final data = response.data as List;

    return data
        .map((item) => IncomeEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<IncomeEventModel>> getEventsByDateRange({
    required String startDate,
    required String endDate,
  }) async {
    final response = await apiClient.dio.get(
      '/calendar/IncomeEvents/get-events-by-date-range',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
      },
    );

    final data = response.data as List;

    return data
        .map((item) => IncomeEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<IncomeEventModel> getEventById(int id) async {
    final response = await apiClient.dio.get(
      '/calendar/IncomeEvents/get-income-event-by-id/$id',
    );

    return IncomeEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<IncomeEventModel> addEvent(IncomeEventModel event) async {
    final response = await apiClient.dio.post(
      '/calendar/IncomeEvents/add-income-event',
      data: event.toCreateUpdateJson(),
    );

    return IncomeEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<IncomeEventModel> updateEvent(IncomeEventModel event) async {
    final response = await apiClient.dio.put(
      '/calendar/IncomeEvents/update-income-event/${event.id}',
      data: event.toCreateUpdateJson(),
    );

    return IncomeEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<void> deleteEvent({
    required int id,
    String deletedBy = 'System',
  }) async {
    await apiClient.dio.delete(
      '/calendar/IncomeEvents/delete-income-event/$id',
      queryParameters: {
        'deletedBy': deletedBy,
      },
    );
  }

  Future<void> confirmAttendance(int id) async {
    await apiClient.dio.post(
      '/calendar/IncomeEvents/confirm-attendance/$id',
    );
  }
}