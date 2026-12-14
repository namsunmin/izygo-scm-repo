import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'product.dart';
import 'stock.dart';
import '../pages/models.dart';

class CartItem {
  final Product product;
  int quantity;
  CartItem({required this.product, this.quantity = 1});
}

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  String _selectedPickupTime = "As soon as possible"; // Default selection

  List<CartItem> get items => List.unmodifiable(_items);
  String get selectedPickupTime => _selectedPickupTime; // Getter for UI

  void setPickupTime(String time) {
    _selectedPickupTime = time;
    notifyListeners();
  }

  double get totalPrice => _items.fold(
      0, (sum, i) => sum + (_parsePrice(i.product.price) * i.quantity));

  double _parsePrice(String display) =>
      double.tryParse(display.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;

  bool addToCart(Product product) {
    final i = _items.indexWhere((e) => e.product.id == product.id);
    final inCart = i >= 0 ? _items[i].quantity : 0;
    if (inCart + 1 > product.stock) return false;

    if (i >= 0) {
      _items[i].quantity++;
    } else {
      _items.add(CartItem(product: product));
    }
    notifyListeners();
    return true;
  }

  void decreaseQuantity(CartItem item) {
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.remove(item);
    }
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _selectedPickupTime = "As soon as possible"; // Reset on clear
    notifyListeners();
  }

  Future<void> checkout(StockProvider stock) async {
    if (_items.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid ?? 'guest';
    final customerName = user?.displayName ?? 'Guest User';
    final customerEmail = user?.email ?? '';

    final orderItems = _items.map((c) => OrderItem(
      productId: c.product.id,
      name: c.product.name,
      price: _parsePrice(c.product.price),
      qty: c.quantity,
    )).toList();

    await FirebaseFirestore.instance.collection('orders').add({
      'userId': userId,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'status': OrderStatus.RECEIVED.name,
      'items': orderItems.map((e) => e.toMap()).toList(),
      'itemsCount': orderItems.fold<int>(0, (sum, e) => sum + e.qty),
      'total': totalPrice,
      'pickupTime': _selectedPickupTime, // Saved to Firestore
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'searchKeywords': _generateKeywords(customerName, orderItems),
    });

    for (final c in _items) {
      await stock.reduceStock(c.product.id, c.quantity);
    }

    clear();
  }

  List<String> _generateKeywords(String name, List<OrderItem> items) {
    final Set<String> keywords = {};
    name.toLowerCase().split(' ').forEach((w) {
      if (w.isNotEmpty) keywords.add(w);
    });
    for (final item in items) {
      item.name.toLowerCase().split(' ').forEach((w) {
        if (w.isNotEmpty) keywords.add(w);
      });
    }
    return keywords.toList();
  }
}