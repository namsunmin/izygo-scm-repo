import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
// Ensure this matches your project's file path for AdminDashboardPage
import 'admin_dashboard.dart';

class AdminOrderDetailPage extends StatelessWidget {
  final String orderId;

  const AdminOrderDetailPage({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Order Details (#${orderId.substring(0, 8)})'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('orders').doc(orderId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Order not found"));
          }

          final data = snapshot.data!.data()!;
          final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
          final statusString = data['status'] ?? 'RECEIVED';
          final status = OrderStatusX.from(statusString);
          final pickup = data['pickupTime'] ?? 'As soon as possible';

          return Column(
            children: [
              // Order Summary Header
              Container(
                padding: const EdgeInsets.all(16),
                color: status.color.withOpacity(0.1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            "Customer: ${data['customerName']}",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.access_time, size: 16, color: Colors.orange),
                            const SizedBox(width: 4),
                            Text("Pickup: $pickup"),
                          ],
                        ),
                      ],
                    ),
                    // Status Chip Helper
                    _statusChip(status),
                  ],
                ),
              ),
              const Divider(height: 0),
              // Items List
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    // Correctly handle num/double for calculations
                    final qty = item['qty'] ?? 1;
                    final price = (item['price'] ?? 0).toDouble();

                    return ListTile(
                      title: Text(
                          item['name'] ?? 'Unknown Item',
                          style: const TextStyle(fontWeight: FontWeight.w600)
                      ),
                      subtitle: Text("RM ${price.toStringAsFixed(2)} x $qty"),
                      trailing: Text(
                          "RM ${(price * qty).toStringAsFixed(2)}",
                          style: const TextStyle(fontWeight: FontWeight.bold)
                      ),
                    );
                  },
                ),
              ),
              // Bottom Total Section
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, -2))
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Total Amount", style: TextStyle(fontSize: 18, color: Colors.grey)),
                    Text(
                        "RM ${(data['total'] ?? 0).toDouble().toStringAsFixed(2)}",
                        style: const TextStyle(
                            fontSize: 24,
                            color: Color(0xFFFF324B),
                            fontWeight: FontWeight.bold
                        )
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // RE-IMPLEMENTED UI HELPERS FROM DASHBOARD
  Widget _statusChip(OrderStatus s) => _pill(s.label, color: s.color);

  Widget _pill(String label, {Color color = Colors.black87}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
    ),
  );
}