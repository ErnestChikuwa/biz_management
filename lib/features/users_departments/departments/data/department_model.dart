class DepartmentModel {
  final int id;
  final String departmentName;
  final String category;
  final String type;
  final String supervisor;
  final String status;
  final DateTime? createdAt;

  const DepartmentModel({
    required this.id,
    required this.departmentName,
    required this.category,
    required this.type,
    required this.supervisor,
    required this.status,
    this.createdAt,
  });

  factory DepartmentModel.empty() {
    return const DepartmentModel(
      id: 0,
      departmentName: '',
      category: '',
      type: '',
      supervisor: '',
      status: 'Active',
    );
  }

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    return DepartmentModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      departmentName: json['departmentName']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      supervisor: json['supervisor']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Active',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'departmentName': departmentName,
      'category': category,
      'type': type,
      'supervisor': supervisor,
      'status': status,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'departmentName': departmentName,
      'category': category,
      'type': type,
      'supervisor': supervisor,
    };
  }

  DepartmentModel copyWith({
    int? id,
    String? departmentName,
    String? category,
    String? type,
    String? supervisor,
    String? status,
    DateTime? createdAt,
  }) {
    return DepartmentModel(
      id: id ?? this.id,
      departmentName: departmentName ?? this.departmentName,
      category: category ?? this.category,
      type: type ?? this.type,
      supervisor: supervisor ?? this.supervisor,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}