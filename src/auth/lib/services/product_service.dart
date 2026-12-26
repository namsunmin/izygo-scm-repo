// lib/services/product_service.dart
import 'dart:convert';
import '../config/api_config.dart';
import 'product.dart';
import 'api_client.dart';

class ProductService {
  final ApiClient api;

  ProductService(this.api);

  Future<List<Product>> fetchProducts() async {
    final res = await api.get("${ApiConfig.baseUrl}/admin/products");
    final data = jsonDecode(res.body) as List;
    return data
        .map((e) => Product.fromMap(e as Map<String, dynamic>, e['id']?.toString() ?? ''))
        .toList();
  }

  /// CR-03: Client-side case-insensitive keyword and category filter helper
  static List<Product> filterProducts({
    required List<Product> products,
    required String query,
    String category = "All Items",
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final normalizedCategory = category.trim().toLowerCase();

    return products.where((p) {
      final matchCat = normalizedCategory == "all items" ||
          p.category.trim().toLowerCase() == normalizedCategory;
      final matchSearch = normalizedQuery.isEmpty ||
          p.name.toLowerCase().contains(normalizedQuery);
      return matchCat && matchSearch;
    }).toList();
  }

  Future<void> createProduct({
    required String name,
    required double price,
    required String category,
    int reorder = 0, // <--- ADDED: Allow passing reorder level
  }) async {
    await api.post(
      "${ApiConfig.baseUrl}/admin/products",
      {
        "name": name,
        "price": price,
        "category": category,
        "stock": 0,
        "reorder": reorder, // <--- CHANGED: Use the passed value instead of 0
        "imagePath": "assets/images/default.png",
      },
    );
  }

  Future<void> updateProduct(Product product) async {
    // Using POST with the product data
    await api.post(
      "${ApiConfig.baseUrl}/admin/products/${product.id}",
      product.toMap(),
    );
  }

  Future<void> deleteProduct(String productId) async {
    // Using POST to delete
    await api.post(
      "${ApiConfig.baseUrl}/admin/products/$productId/delete",
      {},
    );
  }

  Future<void> adjustStock({
    required String productId,
    required int delta,
    required String reason,
  }) async {
    await api.post(
      "${ApiConfig.baseUrl}/admin/stock/adjust",
      {
        "product_id": productId,
        "delta": delta,
        "reason": reason,
      },
    );
  }

  Future<Product> getProduct(String productId) async {
    final res = await api.get("${ApiConfig.baseUrl}/admin/products/$productId");
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return Product.fromMap(data, productId);
  }
}