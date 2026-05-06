import 'package:flutter/foundation.dart';

import '../data/product_model.dart';
import '../data/product_repository.dart';

class ProductController extends ChangeNotifier {
  final ProductRepository repository;

  ProductController({
    required this.repository,
  });

  List<ProductModel> products = [];

  bool loading = false;
  bool refreshing = false;
  bool saving = false;
  bool actionLoading = false;
  bool showingCachedData = false;

  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();

    products = repository.getCachedProducts();
    showingCachedData = products.isNotEmpty;
    notifyListeners();

    try {
      refreshing = true;
      notifyListeners();

      products = await repository.refreshProducts();
      showingCachedData = false;
    } catch (_) {
      error = products.isEmpty
          ? 'Could not load products. Please check your connection.'
          : 'Showing saved products. Could not refresh online data.';
      showingCachedData = products.isNotEmpty;
    } finally {
      loading = false;
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> createProduct(ProductModel product) async {
    saving = true;
    notifyListeners();

    try {
      await repository.createProduct(product);
      products = await repository.refreshProducts();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updateProduct(ProductModel product) async {
    saving = true;
    notifyListeners();

    try {
      await repository.updateProduct(product);
      products = await repository.refreshProducts();
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> updatePricePerUnit({
    required int id,
    required double price,
  }) async {
    await _runAction(
          () => repository.updatePricePerUnit(id: id, price: price),
    );
  }

  Future<void> deleteProduct(int id) async {
    await _runAction(() => repository.deleteProduct(id));
  }

  Future<void> _runAction(Future<void> Function() action) async {
    actionLoading = true;
    notifyListeners();

    try {
      await action();
      products = await repository.refreshProducts();
    } finally {
      actionLoading = false;
      notifyListeners();
    }
  }
}