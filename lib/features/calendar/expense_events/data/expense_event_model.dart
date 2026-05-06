class ExpenseEventModel {
  final int id;
  final int? originalId;
  final DateTime dateOfEvent;
  final String time;
  final String duration;
  final String endTime;
  final String eventName;
  final double expectedExpenditureAmount;
  final String delegatedPersonel;
  final bool isConfirmed;
  final DateTime? confirmedAt;
  final DateTime? createdAt;
  final DateTime? modifiedAt;
  final DateTime? deletedAt;
  final String? deletedBy;

  const ExpenseEventModel({
    required this.id,
    this.originalId,
    required this.dateOfEvent,
    required this.time,
    required this.duration,
    required this.endTime,
    required this.eventName,
    required this.expectedExpenditureAmount,
    required this.delegatedPersonel,
    required this.isConfirmed,
    this.confirmedAt,
    this.createdAt,
    this.modifiedAt,
    this.deletedAt,
    this.deletedBy,
  });

  factory ExpenseEventModel.fromJson(Map<String, dynamic> json) {
    return ExpenseEventModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      originalId: int.tryParse(json['originalId']?.toString() ?? ''),
      dateOfEvent:
      DateTime.tryParse(json['dateOfEvent']?.toString() ?? '') ??
          DateTime.now(),
      time: json['time']?.toString() ?? '',
      duration: json['duration']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      eventName: json['eventName']?.toString() ?? '',
      expectedExpenditureAmount: double.tryParse(
        json['expectedExpenditureAmount']?.toString() ?? '0',
      ) ??
          0,
      delegatedPersonel: json['delegatedPersonel']?.toString() ?? '',
      isConfirmed: json['isConfirmed'] == true,
      confirmedAt: DateTime.tryParse(json['confirmedAt']?.toString() ?? ''),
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
      'dateOfEvent': dateOfEvent.toIso8601String(),
      'time': time,
      'duration': duration,
      'endTime': endTime,
      'eventName': eventName,
      'expectedExpenditureAmount': expectedExpenditureAmount,
      'delegatedPersonel': delegatedPersonel,
      'isConfirmed': isConfirmed,
      'confirmedAt': confirmedAt?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'modifiedAt': modifiedAt?.toIso8601String(),
      'deletedAt': deletedAt?.toIso8601String(),
      'deletedBy': deletedBy,
    };
  }

  Map<String, dynamic> toCreateUpdateJson() {
    return {
      'dateOfEvent': dateOfEvent.toIso8601String(),
      'time': time,
      'duration': duration,
      'eventName': eventName,
      'expectedExpenditureAmount': expectedExpenditureAmount,
      'delegatedPersonel': delegatedPersonel,
    };
  }
}