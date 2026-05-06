class ProductModel {
  final int id;
  final String productId;
  final String productName;
  final String category;
  final String description;
  final double pricePerUnit;
  final double currentInStockInUnit;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProductModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.category,
    required this.description,
    required this.pricePerUnit,
    required this.currentInStockInUnit,
    this.createdAt,
    this.updatedAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      productId: json['productId']?.toString() ?? '',
      productName: json['productName']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      pricePerUnit: double.tryParse(json['pricePerUnit']?.toString() ?? '0') ?? 0,
      currentInStockInUnit:
      double.tryParse(json['currentInStockInUnit']?.toString() ?? '0') ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'category': category,
      'description': description,
      'pricePerUnit': pricePerUnit,
      'currentInStockInUnit': currentInStockInUnit,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'productName': productName,
      'category': category,
      'description': description,
      'pricePerUnit': pricePerUnit,
      'currentInStockInUnit': currentInStockInUnit,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'productName': productName,
      'category': category,
      'description': description,
      'pricePerUnit': pricePerUnit,
    };
  }
}