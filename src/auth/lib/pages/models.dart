// lib/pages/models.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus { RECEIVED, PROCESSING, READY, COMPLETED, CANCELLED }

OrderStatus statusFromString(String s) =>
    OrderStatus.values.firstWhere((e) => e.name == s,
        orElse: () => OrderStatus.RECEIVED);

class OrderItem {
  final String productId;
  final String name;
  final double price;
  final int qty;

  const OrderItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.qty,
  });

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'name': name,
    'price': price,
    'qty': qty,
  };

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
    productId: m['productId'] ?? '',
    name: m['name'] ?? '',
    price: (m['price'] ?? 0).toDouble(),
    qty: (m['qty'] ?? 0) as int,
  );
}

class AppOrder {
  final String id;
  final String userId;
  final String customerName;
  final OrderStatus status;
  final List<OrderItem> items;
  final double total;
  final DateTime createdAt;
  final String pickupTime;
  final String? cancelReason;

  const AppOrder({
    required this.id,
    required this.userId,
    required this.customerName,
    required this.status,
    required this.items,
    required this.total,
    required this.createdAt,
    required this.pickupTime,
    this.cancelReason,
  });

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'customerName': customerName,
    'status': status.name,
    'items': items.map((e) => e.toMap()).toList(),
    'total': total,
    'createdAt': Timestamp.fromDate(createdAt),
    'pickupTime': pickupTime,
    'cancelReason': cancelReason,
  };

  factory AppOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppOrder(
      id: doc.id, // Uses the original alphanumeric Firestore ID
      userId: d['userId'] ?? '',
      customerName: d['customerName'] ?? '',
      status: statusFromString(d['status'] ?? 'RECEIVED'),
      items: (d['items'] as List? ?? [])
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      total: (d['total'] ?? 0).toDouble(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      pickupTime: d['pickupTime'] ?? 'As soon as possible',
      cancelReason: d['cancelReason'],
    );
  }
}