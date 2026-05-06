import 'package:connectivity_plus/connectivity_plus.dart';

import 'product_local_data_source.dart';
import 'product_model.dart';
import 'product_remote_data_source.dart';

class ProductRepository {
  final ProductRemoteDataSource remote;
  final ProductLocalDataSource local;

  ProductRepository({
    required this.remote,
    required this.local,
  });

  Future<bool> get hasInternet async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  List<ProductModel> getCachedProducts() {
    return local.getProducts();
  }

  Future<List<ProductModel>> refreshProducts() async {
    if (!await hasInternet) return local.getProducts();

    final products = await remote.loadProducts();
    await local.saveProducts(products);

    return products;
  }

  Future<void> createProduct(ProductModel product) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Creating a product requires internet.');
    }

    await remote.createProduct(product);
    await local.saveProducts(await remote.loadProducts());
  }

  Future<void> updateProduct(ProductModel product) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating a product requires internet.');
    }

    await remote.updateProduct(product);
    await local.saveProducts(await remote.loadProducts());
  }

  Future<void> updatePricePerUnit({
    required int id,
    required double price,
  }) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Updating price requires internet.');
    }

    await remote.updatePricePerUnit(id: id, price: price);
    await local.saveProducts(await remote.loadProducts());
  }

  Future<void> deleteProduct(int id) async {
    if (!await hasInternet) {
      throw Exception('You are offline. Deleting a product requires internet.');
    }

    await remote.deleteProduct(id);
    await local.saveProducts(await remote.loadProducts());
  }
}