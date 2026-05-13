import '../../../../core/network/api_client.dart';
import 'product_model.dart';

class ProductRemoteDataSource {
  final ApiClient apiClient;

  ProductRemoteDataSource({
    required this.apiClient,
  });

  Future<List<ProductModel>> loadProducts() async {
    final response = await apiClient.dio.get(
      '/butchery/ProductManagement/load-products',
    );

    final data = response.data as List;

    return data
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> createProduct(ProductModel product) async {
    await apiClient.dio.post(
      '/butchery/ProductManagement/create-product',
      data: product.toCreateJson(),
    );
  }

  Future<void> updateProduct(ProductModel product) async {
    await apiClient.dio.put(
      '/butchery/ProductManagement/update-product/${product.id}',
      data: product.toUpdateJson(),
    );
  }

  Future<double> getPricePerUnit(int id) async {
    final response = await apiClient.dio.get(
      '/butchery/ProductManagement/get-price-per-unit/$id',
    );

    return double.tryParse(response.data.toString()) ?? 0;
  }

  Future<void> updatePricePerUnit({
    required int id,
    required double price,
  }) async {
    await apiClient.dio.put(
      '/butchery/ProductManagement/update-price-per-unit/$id',
      data: price,
    );
  }

  Future<void> deleteProduct(int id) async {
    await apiClient.dio.delete(
      '/butchery/ProductManagement/delete-product/$id',
    );
  }
}