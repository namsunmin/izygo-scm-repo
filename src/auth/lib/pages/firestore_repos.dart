// lib/pages/firestore_repos.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'models.dart';
import '../services/product.dart' as prod;

class FirestoreRepos {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');
  static CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  Stream<List<prod.Product>> streamProducts() => _products
      .orderBy('name')
      .snapshots()
      .map((snap) => snap.docs.map((d) => prod.Product.fromMap(d.data(), d.id)).toList());

  Future<void> updateProductStock(String id, int newStock) =>
      _products.doc(id).update({'stock': newStock});

  Future<String> createOrder({
    required String userId,
    required String customerName,
    required List<OrderItem> items,
    required String pickupTime,
  }) async {
    final total = items.fold<double>(0.0, (acc, e) => acc + (e.price * e.qty.toDouble()));

    final doc = await _orders.add({
      'userId': userId,
      'customerName': customerName,
      'status': OrderStatus.RECEIVED.name,
      'items': items.map((e) => e.toMap()).toList(),
      'total': total,
      'pickupTime': pickupTime,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // The document ID (id) remains alphanumeric with case sensitivity
    await doc.update({'qr': doc.id});
    return doc.id;
  }

  Stream<List<AppOrder>> streamAdminOrders({OrderStatus? status}) {
    Query<Map<String, dynamic>> q = _orders.orderBy('createdAt', descending: true);
    if (status != null) q = q.where('status', isEqualTo: status.name);
    return q.snapshots().map((s) => s.docs.map(AppOrder.fromDoc).toList());
  }

  Stream<List<AppOrder>> streamMyOrders(String uid) => _orders
      .where('userId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(AppOrder.fromDoc).toList());

  Future<void> transitionOrder(String orderId, OrderStatus next, {String? cancelReason}) {
    final Map<String, dynamic> updateData = {'status': next.name};
    if (next == OrderStatus.CANCELLED && cancelReason != null) {
      updateData['cancelReason'] = cancelReason;
    }
    return _orders.doc(orderId).update(updateData);
  }

  Future<AppOrder?> fetchOrderById(String orderId) async {
    final doc = await _orders.doc(orderId).get();
    if (!doc.exists) return null;
    return AppOrder.fromDoc(doc);
  }

  Future<void> verifyQrAndComplete({required String code}) async {
    // SIMULATED CR-01: Try document ID first, then fall back to the 'qr' field.
    var ref = _orders.doc(code);
    var snap = await ref.get();
    if (!snap.exists) {
      // SIMULATED CR-01: Placeholder fallback lookup by 'qr' field.
      final qrQuery = await _orders.where('qr', isEqualTo: code).limit(1).get();
      if (qrQuery.docs.isEmpty) throw Exception('Order not found');
      snap = qrQuery.docs.first;
      ref = snap.reference;
    }

    // SIMULATED CR-01: Allow completion only when current status is READY.
    final data = snap.data();
    final currentStatus = data?['status'] as String?;
    if (currentStatus != OrderStatus.READY.name) {
      throw Exception(
        'Invalid order status for pickup: ${currentStatus ?? 'UNKNOWN'} '
        '(expected ${OrderStatus.READY.name})',
      );
    }

    await ref.update({
      'status': OrderStatus.COMPLETED.name,
      'completedAt': FieldValue.serverTimestamp(),
    });
  }
}
