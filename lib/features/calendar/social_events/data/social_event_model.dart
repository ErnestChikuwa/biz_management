class SocialEventModel {
  final int id;
  final int? originalId;
  final String eventName;
  final String category;
  final DateTime dateOfEvent;
  final String startTime;
  final String endTime;
  final DateTime? createdAt;
  final DateTime? modifiedAt;
  final DateTime? deletedAt;
  final String? deletedBy;

  const SocialEventModel({
    required this.id,
    this.originalId,
    required this.eventName,
    required this.category,
    required this.dateOfEvent,
    required this.startTime,
    required this.endTime,
    this.createdAt,
    this.modifiedAt,
    this.deletedAt,
    this.deletedBy,
  });

  factory SocialEventModel.fromJson(Map<String, dynamic> json) {
    return SocialEventModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      originalId: int.tryParse(json['originalId']?.toString() ?? ''),
      eventName: json['eventName']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      dateOfEvent:
      DateTime.tryParse(json['dateOfEvent']?.toString() ?? '') ??
          DateTime.now(),
      startTime: json['startTime']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      modifiedAt: DateTime.tryParse(json['modifiedAt']?.toString() ?? ''),
      deletedAt: DateTime.tryParse(json['deletedAt']?.toString() ?? ''),
      deletedBy: json['deletedBy']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'originalId': originalId,
      'eventName': eventName,
      'category': category,
      'dateOfEvent': dateOfEvent.toIso8601String(),
      'startTime': startTime,
      'endTime': endTime,
      'createdAt': createdAt?.toIso8601String(),
      'modifiedAt': modifiedAt?.toIso8601String(),
      'deletedAt': deletedAt?.toIso8601String(),
      'deletedBy': deletedBy,
    };
  }

  Map<String, dynamic> toCreateUpdateJson() {
    return {
      'eventName': eventName,
      'category': category,
      'dateOfEvent': dateOfEvent.toIso8601String(),
      'startTime': startTime,
      'endTime': endTime,
    };
  }
}