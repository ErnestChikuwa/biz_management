class DriverModel {
  final int id;
  final int userId;
  final int vehicleId;
  final DateTime dateOfLicenseIssue;
  final String experienceInYearsAndMonths;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String userFirstName;
  final String userLastName;
  final String userPhone;
  final String vehicleName;
  final String vehicleModel;
  final String vehicleNumberPlate;

  const DriverModel({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.dateOfLicenseIssue,
    required this.experienceInYearsAndMonths,
    required this.status,
    this.createdAt,
    this.updatedAt,
    required this.userFirstName,
    required this.userLastName,
    required this.userPhone,
    required this.vehicleName,
    required this.vehicleModel,
    required this.vehicleNumberPlate,
  });

  String get fullName => '$userFirstName $userLastName'.trim();

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      userId: int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      vehicleId: int.tryParse(json['vehicleId']?.toString() ?? '0') ?? 0,
      dateOfLicenseIssue:
      DateTime.tryParse(json['dateOfLicenseIssue']?.toString() ?? '') ??
          DateTime.now(),
      experienceInYearsAndMonths:
      json['experienceInYearsAndMonths']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      userFirstName: json['userFirstName']?.toString() ?? '',
      userLastName: json['userLastName']?.toString() ?? '',
      userPhone: json['userPhone']?.toString() ?? '',
      vehicleName: json['vehicleName']?.toString() ?? '',
      vehicleModel: json['vehicleModel']?.toString() ?? '',
      vehicleNumberPlate: json['vehicleNumberPlate']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'vehicleId': vehicleId,
      'dateOfLicenseIssue': dateOfLicenseIssue.toIso8601String(),
      'experienceInYearsAndMonths': experienceInYearsAndMonths,
      'status': status,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'userFirstName': userFirstName,
      'userLastName': userLastName,
      'userPhone': userPhone,
      'vehicleName': vehicleName,
      'vehicleModel': vehicleModel,
      'vehicleNumberPlate': vehicleNumberPlate,
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'userId': userId,
      'vehicleId': vehicleId,
      'dateOfLicenseIssue': dateOfLicenseIssue.toIso8601String(),
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'vehicleId': vehicleId,
      'dateOfLicenseIssue': dateOfLicenseIssue.toIso8601String(),
    };
  }
}