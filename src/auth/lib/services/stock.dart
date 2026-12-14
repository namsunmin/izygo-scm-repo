// lib/services/stock.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'product.dart';

class StockProvider extends ChangeNotifier {
  final CollectionReference<Map<String, dynamic>> _productsRef =
  FirebaseFirestore.instance.collection('products');

  List<Product> _products = [];
  StreamSubscription? _subscription;

  StockProvider() {
    _init();
  }

  void _init() {
    _subscription = _productsRef.orderBy('name').snapshots().listen((snapshot) {
      if (snapshot.docs.isEmpty) {
        _seedDatabase();
      } else {
        _products = snapshot.docs.map((doc) {
          return Product.fromMap(doc.data(), doc.id);
        }).toList();
        notifyListeners();
      }
    }, onError: (e) {
      print("Firestore Error: $e");
    });
  }

  Future<void> _seedDatabase() async {
    for (var p in _initialData) {
      final doc = await _productsRef.doc(p.id).get();
      if (!doc.exists) {
        await _productsRef.doc(p.id).set(p.toMap());
      }
    }
  }

  List<Product> get products => List.unmodifiable(_products);

  Product? byId(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  final List<String> categories = const [
    'All Items', 'Beverage', 'Dairy', 'Snacks', 'Ice Cream', 'Pastries',
  ];

  Future<void> reduceStock(String productId, int qty) async {
    await _productsRef.doc(productId).update({
      'stock': FieldValue.increment(-qty),
    });
  }

  // ADDED: Method to return items to inventory upon cancellation
  Future<void> restoreStock(String productId, int qty) async {
    await _productsRef.doc(productId).update({
      'stock': FieldValue.increment(qty),
    });
  }

  Future<void> addProduct(Product p) async {
    await _productsRef.doc(p.id).set(p.toMap());
  }

  Future<void> updateProduct(String id, Map<String, dynamic> data) async {
    await _productsRef.doc(id).update(data);
  }

  Future<void> deleteProduct(String id) async {
    await _productsRef.doc(id).delete();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  final List<Product> _initialData = [
    Product(id: 'p1', name: 'Whole Milk 1L', price: 'RM4.90', stock: 12, category: 'Dairy', imagePath: 'assets/images/milk.jpg', reorder: 5),
    Product(id: 'p2', name: 'Super Ring', price: 'RM3.70', stock: 25, category: 'Snacks', imagePath: 'assets/images/super ring.jpg', reorder: 10),
    Product(id: 'p3', name: 'Calpis', price: 'RM5.00', stock: 25, category: 'Beverage', imagePath: 'assets/images/calpis.jpg', reorder: 10),
    Product(id: 'p4', name: 'Cola', price: 'RM2.50', stock: 25, category: 'Beverage', imagePath: 'assets/images/cola.jpg', reorder: 10),
    Product(id: 'p5', name: 'Croissant', price: 'RM1.80', stock: 25, category: 'Pastries', imagePath: 'assets/images/croissant.jpg', reorder: 10),
    Product(id: 'p6', name: 'Nestle Crunch Ice Cream', price: 'RM4.00', stock: 25, category: 'Ice Cream', imagePath: 'assets/images/ice cream.jpg', reorder: 10),
    Product(id: 'p7', name: 'Mineral Water', price: 'RM1.00', stock: 25, category: 'Beverage', imagePath: 'assets/images/water.png', reorder: 10),
  ];
}