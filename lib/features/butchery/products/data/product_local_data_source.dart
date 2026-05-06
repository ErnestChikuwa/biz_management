import 'package:hive/hive.dart';
import 'product_model.dart';

class ProductLocalDataSource {
  static const String boxName = 'products_box';
  static const String productsKey = 'products';

  final Box box = Hive.box(boxName);

  Future<void> saveProducts(List<ProductModel> products) async {
    await box.put(
      productsKey,
      products.map((product) => product.toJson()).toList(),
    );
  }

  List<ProductModel> getProducts() {
    final raw = box.get(productsKey);
    if (raw == null) return [];

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return list.map(ProductModel.fromJson).toList();
  }

  Future<void> clearProducts() async {
    await box.delete(productsKey);
  }
}