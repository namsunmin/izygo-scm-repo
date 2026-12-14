import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text("Please log in to view orders."));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        title: const Text("My Orders", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text("No past orders found.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final orders = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final data = doc.data() as Map<String, dynamic>;

              return _buildOrderCard(context, doc.id, data);
            },
          );
        },
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, String id, Map<String, dynamic> data) {
    final status = data['status'] ?? 'UNKNOWN';
    final num totalVal = data['total'] ?? 0;

    int calculatedItemCount = 0;
    if (data['items'] != null && data['items'] is List) {
      for (var item in data['items']) {
        final dynamic quantityValue = item['qty'] ?? item['quantity'] ?? 1;
        calculatedItemCount += (quantityValue is num) ? quantityValue.toInt() : 1;
      }
    }

    final date = data['createdAt'] != null
        ? (data['createdAt'] as Timestamp).toDate().toString().split('.')[0]
        : "Just now";

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailPage(orderId: id, orderData: data),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Previews original ID case-sensitively
                  Text("Order #$id",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  _statusChip(status),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("$calculatedItemCount items", style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(date, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                  Row(
                    children: [
                      Text("RM ${totalVal.toStringAsFixed(2)}",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFFF324B))),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    Color color;
    switch (status) {
      case 'RECEIVED': color = Colors.blueGrey; break;
      case 'PROCESSING': color = Colors.orange; break;
      case 'READY': color = Colors.green; break;
      case 'COMPLETED': color = Colors.teal; break;
      case 'CANCELLED': color = Colors.red; break;
      default: color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}

class OrderDetailPage extends StatelessWidget {
  final String orderId;
  final Map<String, dynamic> orderData;

  const OrderDetailPage({super.key, required this.orderId, required this.orderData});

  @override
  Widget build(BuildContext context) {
    final items = List<Map<String, dynamic>>.from(orderData['items'] ?? []);
    final status = orderData['status'] ?? 'UNKNOWN';
    final cancelReason = orderData['cancelReason'] as String?;
    final num totalVal = orderData['total'] ?? 0;

    // FIX: Changed 'data' to 'orderData' as seen in the image error
    final dateStr = orderData['createdAt'] != null
        ? (orderData['createdAt'] as Timestamp).toDate().toString().split('.')[0]
        : "Unknown Date";

    final pickupTime = orderData['pickupTime'] ?? 'As soon as possible';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Order Details", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: _getStatusColor(status).withOpacity(0.1),
              child: Column(
                children: [
                  Text("Order Status", style: TextStyle(color: _getStatusColor(status), fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(status, style: TextStyle(color: _getStatusColor(status), fontWeight: FontWeight.bold, fontSize: 20)),

                  if (status == 'CANCELLED' && cancelReason != null && cancelReason.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(color: Colors.redAccent),
                    const Text("Reason for cancellation:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red)),
                    const SizedBox(height: 4),
                    Text(cancelReason, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (status != 'CANCELLED') ...[
              const Text("Show this QR to Admin", style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 8),
              QrImageView(
                data: orderData['qr'] ?? orderId,
                version: QrVersions.auto,
                size: 160.0,
              ),
              const SizedBox(height: 12),

              // CASE SENSITIVE ALPHANUMERIC ID
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  orderId,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 28,
                    color: Colors.black,
                    letterSpacing: 4.0,
                  ),
                ),
              ),
              const Divider(height: 40, thickness: 8, color: Color(0xFFF9F9FB)),
            ],

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  title: Text(item['name'] ?? 'Item', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("Qty: ${item['qty'] ?? 1}"),
                  trailing: Text("RM ${((item['price'] ?? 0) as num).toStringAsFixed(2)}"),
                );
              },
            ),
            Container(
              padding: const EdgeInsets.all(20),
              color: const Color(0xFFF9F9FB),
              child: Column(
                children: [
                  _row("Order ID", "#$orderId"),
                  const SizedBox(height: 8),
                  _row("Date", dateStr),
                  const SizedBox(height: 8),
                  _row("Pickup Time", pickupTime),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total Amount", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text("RM ${totalVal.toStringAsFixed(2)}",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFFFF324B))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'RECEIVED': return Colors.blueGrey;
      case 'PROCESSING': return Colors.orange;
      case 'READY': return Colors.green;
      case 'COMPLETED': return Colors.teal;
      case 'CANCELLED': return Colors.red;
      default: return Colors.grey;
    }
  }
}