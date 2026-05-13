import '../../../../core/network/api_client.dart';
import 'social_event_model.dart';

class SocialEventRemoteDataSource {
  final ApiClient apiClient;

  SocialEventRemoteDataSource({
    required this.apiClient,
  });

  Future<List<SocialEventModel>> getAllEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/SocialEvents/get-all-social-events',
    );

    final data = response.data as List;

    return data
        .map((item) => SocialEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<SocialEventModel>> getLiveEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/SocialEvents/get-live-events',
    );

    final data = response.data as List;

    return data
        .map((item) => SocialEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<SocialEventModel>> getDeletedEvents() async {
    final response = await apiClient.dio.get(
      '/calendar/SocialEvents/get-deleted-social-events',
    );

    final data = response.data as List;

    return data
        .map((item) => SocialEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<SocialEventModel>> getEventsByDateRange({
    required String startDate,
    required String endDate,
  }) async {
    final response = await apiClient.dio.get(
      '/calendar/SocialEvents/get-events-by-date-range',
      queryParameters: {
        'startDate': startDate,
        'endDate': endDate,
      },
    );

    final data = response.data as List;

    return data
        .map((item) => SocialEventModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<SocialEventModel> getEventById(int id) async {
    final response = await apiClient.dio.get(
      '/calendar/SocialEvents/get-social-event-by-id/$id',
    );

    return SocialEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<SocialEventModel> addEvent(SocialEventModel event) async {
    final response = await apiClient.dio.post(
      '/calendar/SocialEvents/add-social-event',
      data: event.toCreateUpdateJson(),
    );

    return SocialEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<SocialEventModel> updateEvent(SocialEventModel event) async {
    final response = await apiClient.dio.put(
      '/calendar/SocialEvents/update-social-event/${event.id}',
      data: event.toCreateUpdateJson(),
    );

    return SocialEventModel.fromJson(
      Map<String, dynamic>.from(response.data),
    );
  }

  Future<void> deleteEvent({
    required int id,
    String deletedBy = 'System',
  }) async {
    await apiClient.dio.delete(
      '/calendar/SocialEvents/delete-social-event/$id',
      queryParameters: {
        'deletedBy': deletedBy,
      },
    );
  }
}