// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/product.dart';
import 'admin_page.dart';
import 'admin_scanner_page.dart';
import '../services/stock.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({Key? key}) : super(key: key);

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage>
    with TickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminPage()),
              );
            },
            icon: const Icon(Icons.edit_note, color: Colors.blue),
            label: const Text("Manage Products", style: TextStyle(color: Colors.blue)),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            tooltip: "Logout",
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: Colors.black54,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Orders'),
            Tab(text: 'Inventory'),
            Tab(text: 'Users'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: const [
          _OverviewTab(),
          _OrdersTab(),
          _InventoryTab(),
          _UsersTab(),
        ],
      ),
    );
  }
}

enum OrderStatus { received, processing, ready, completed, cancelled }

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.received: return 'RECEIVED';
      case OrderStatus.processing: return 'PROCESSING';
      case OrderStatus.ready: return 'READY';
      case OrderStatus.completed: return 'COMPLETED';
      case OrderStatus.cancelled: return 'CANCELLED';
    }
  }

  Color get color {
    switch (this) {
      case OrderStatus.received: return Colors.blueGrey;
      case OrderStatus.processing: return Colors.amber;
      case OrderStatus.ready: return Colors.teal;
      case OrderStatus.completed: return Colors.green;
      case OrderStatus.cancelled: return Colors.redAccent;
    }
  }

  static OrderStatus from(String s) =>
      OrderStatus.values.firstWhere((e) => e.label == s,
          orElse: () => OrderStatus.received);
}

class AdminService {
  static final _db = FirebaseFirestore.instance;

  static Future<num> totalRevenue() async {
    final qs = await _db
        .collection('orders')
        .where('status', isEqualTo: 'COMPLETED')
        .get();
    double sum = 0.0;
    for (final d in qs.docs) {
      final val = d.data()['total'];
      if (val is num) sum += val;
      else if (val is String) sum += double.tryParse(val) ?? 0.0;
    }
    return sum;
  }

  static Future<int> totalOrders() async {
    final agg = await _db.collection('orders').count().get();
    return (agg.count) ?? 0;
  }

  static Future<int> totalProducts() async {
    final agg = await _db.collection('products').count().get();
    return (agg.count) ?? 0;
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> recentOrdersStream({int limit = 10}) {
    return _db.collection('orders').orderBy('createdAt', descending: true).limit(limit).snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> ordersStream({OrderStatus? status}) {
    Query<Map<String, dynamic>> q = _db.collection('orders').orderBy('createdAt', descending: true);
    if (status != null) q = q.where('status', isEqualTo: status.label);
    return q.snapshots();
  }

  static Future<void> transitionOrder({required String orderId, required OrderStatus to, String? cancelReason}) async {
    final doc = _db.collection('orders').doc(orderId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (!snap.exists) throw 'Order not found';
      final update = <String, dynamic>{
        'status': to.label,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (to == OrderStatus.completed) update['completedAt'] = FieldValue.serverTimestamp();
      if (to == OrderStatus.cancelled && cancelReason != null) {
        update['cancelReason'] = cancelReason;
      }
      tx.update(doc, update);
    });
  }

  static Future<String> verifyPickupByCode(String code) async {
    final qs = await _db.collection('orders').where('qr', isEqualTo: code).limit(1).get();
    if (qs.docs.isNotEmpty) {
      final d = qs.docs.first;
      if (d['status'] == 'CANCELLED') return 'Cannot complete a Cancelled order.';
      await transitionOrder(orderId: d.id, to: OrderStatus.completed);
      return 'Order ${d.id} marked COMPLETED';
    } else {
      final docIdSnap = await _db.collection('orders').doc(code).get();
      if (docIdSnap.exists) {
        if (docIdSnap['status'] == 'CANCELLED') return 'Cannot complete a Cancelled order.';
        await transitionOrder(orderId: docIdSnap.id, to: OrderStatus.completed);
        return 'Order ${docIdSnap.id} marked COMPLETED';
      }
      return 'No order found for code $code';
    }
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> productsStream() {
    return _db.collection('products').orderBy('createdAt', descending: true).snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> usersStream() {
    return _db.collection('users').snapshots();
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, num>>(
      future: _loadMetrics(),
      builder: (context, snap) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _metricRow(snap.data),
              const SizedBox(height: 16),
              const _RecentOrdersCard(),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, num>> _loadMetrics() async {
    return {
      'revenue': await AdminService.totalRevenue(),
      'orders': await AdminService.totalOrders(),
      'products': await AdminService.totalProducts(),
    };
  }

  Widget _metricRow(Map<String, num>? m) {
    final revenue = m?['revenue'] ?? 0;
    final orders = m?['orders'] ?? 0;
    final products = m?['products'] ?? 0;

    Widget card(String title, String value, IconData icon, Color color) {
      return Expanded(
        child: card_style(title, value, icon, color),
      );
    }

    return Row(
      children: [
        card('Revenue', 'RM ${revenue.toStringAsFixed(2)}', Icons.payments_outlined, Colors.green),
        const SizedBox(width: 8),
        card('Orders', '$orders', Icons.receipt_long_outlined, Colors.blue),
        const SizedBox(width: 8),
        card('Products', '$products', Icons.inventory_2_outlined, Colors.orange),
      ],
    );
  }

  Widget card_style(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(backgroundColor: color.withOpacity(0.12), foregroundColor: color, child: Icon(icon, size: 20)),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 4),
            FittedBox(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22))),
          ],
        ),
      ),
    );
  }
}

class _RecentOrdersCard extends StatelessWidget {
  const _RecentOrdersCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Recent Orders', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              TextButton(onPressed: () => DefaultTabController.of(context)?.animateTo(1), child: const Text('View All')),
            ]),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: AdminService.recentOrdersStream(limit: 5),
              builder: (ctx, snap) {
                if (!snap.hasData) return const LinearProgressIndicator();
                final docs = snap.data!.docs;
                if (docs.isEmpty) return const Text('No orders yet.');
                return Column(children: docs.map((d) => _orderTileMini(context, d)).toList());
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderTileMini(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final status = OrderStatusX.from(data['status'] ?? 'RECEIVED');
    final pickup = data['pickupTime'] ?? 'Asap';
    // Display strictly numeric orderNumber
    final orderNum = data['orderNumber']?.toString() ?? d.id.substring(0, 6).toUpperCase();

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminOrderDetailPage(orderId: d.id),
          ),
        );
      },
      title: Row(
        children: [
          Text('#$orderNum', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          _statusChip(status),
          const Spacer(),
          _pill(pickup, color: Colors.blueAccent),
        ],
      ),
      subtitle: Text(data['customerName'] ?? 'Customer'),
      trailing: Text('RM ${(data['total'] ?? 0).toDouble().toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

class _OrdersTab extends StatefulWidget {
  const _OrdersTab({Key? key}) : super(key: key);
  @override
  State<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<_OrdersTab> {
  String _search = '';
  OrderStatus? _filter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _searchBar(
            hint: 'Search orders...',
            onChanged: (v) => setState(() => _search = v),
            onFilterPressed: () async {
              final s = await _selectStatus(context, _filter);
              setState(() => _filter = s);
            },
            filterLabel: _filter?.label ?? 'ALL',
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: AdminService.ordersStream(status: _filter),
              builder: (ctx, snap) {
                if (snap.hasError) return const Center(child: Text("Database Error"));
                if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snap.hasData || snap.data!.docs.isEmpty) return const Center(child: Text('No orders found.'));

                final docs = snap.data!.docs;
                final filteredDocs = docs.where((d) {
                  if (_search.isEmpty) return true;
                  final id = d.id.toLowerCase();
                  final orderNum = (d.data()['orderNumber'] ?? '').toString().toLowerCase();
                  final name = (d.data()['customerName'] ?? '').toString().toLowerCase();
                  final query = _search.toLowerCase();
                  return id.contains(query) || name.contains(query) || orderNum.contains(query);
                }).toList();

                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredDocs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _orderCard(filteredDocs[i]),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blue,
        onPressed: () async {
          final msg = await _promptVerifyPickup(context);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        },
        icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
        label: const Text("Verify & Complete", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _orderCard(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final status = OrderStatusX.from(data['status'] ?? 'RECEIVED');
    final orderNum = data['orderNumber']?.toString() ?? d.id.substring(0, 6).toUpperCase();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminOrderDetailPage(orderId: d.id))),
        child: ListTile(
          title: Row(
            children: [
              Text('#$orderNum', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              _statusChip(status),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data['customerName'] ?? 'Customer'),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.access_time, size: 14, color: Colors.orange),
                const SizedBox(width: 4),
                Text('Pickup: ${data['pickupTime'] ?? 'As soon as possible'}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
              ]),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('RM ${(data['total'] ?? 0).toDouble().toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 4),
              _orderMenu(d.id, status),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orderMenu(String orderId, OrderStatus current) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (sel) async {
        final targetStatus = OrderStatusX.from(sel);
        if (targetStatus == OrderStatus.cancelled) {
          final reason = await _promptCancelReason(context);
          if (reason != null && reason.isNotEmpty) {
            // Restore inventory before marking as cancelled
            final orderDoc = await FirebaseFirestore.instance.collection('orders').doc(orderId).get();
            final items = List<Map<String, dynamic>>.from(orderDoc.data()?['items'] ?? []);
            final stock = context.read<StockProvider>();
            for (var item in items) {
              await stock.restoreStock(item['productId'], item['qty'] ?? 1);
            }
            await AdminService.transitionOrder(orderId: orderId, to: targetStatus, cancelReason: reason);
          }
        } else {
          await AdminService.transitionOrder(orderId: orderId, to: targetStatus);
        }
      },
      itemBuilder: (ctx) => OrderStatus.values.map((s) => PopupMenuItem(value: s.label, child: Text(s.label))).toList(),
    );
  }

  Future<String?> _promptCancelReason(BuildContext context) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Order'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Reason for cancellation', border: OutlineInputBorder()), maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('Confirm Cancellation')),
        ],
      ),
    );
  }

  Future<String> _promptVerifyPickup(BuildContext context) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Verify pickup'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Pickup Code', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(icon: const Icon(Icons.qr_code_scanner), label: const Text("Scan QR"),
              onPressed: () async {
                final code = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScannerPage()));
                if (code != null) ctrl.text = code;
              })),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: Text('Verify')),
        ],
      ),
    );
    return (res == null || res.isEmpty) ? 'Cancelled' : AdminService.verifyPickupByCode(res);
  }
}

class AdminOrderDetailPage extends StatelessWidget {
  final String orderId;
  const AdminOrderDetailPage({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order Details'), elevation: 0, backgroundColor: Colors.white, foregroundColor: Colors.black),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('orders').doc(orderId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || !snapshot.data!.exists) return const Center(child: Text("Order not found"));
          final data = snapshot.data!.data()!;
          final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
          final status = OrderStatusX.from(data['status'] ?? 'RECEIVED');
          final orderNum = data['orderNumber']?.toString() ?? orderId.substring(0, 6).toUpperCase();

          return Column(children: [
            Container(width: double.infinity, padding: const EdgeInsets.all(16), color: status.color.withOpacity(0.1), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text("Order: #$orderNum", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                _statusChip(status)
              ]),
              const SizedBox(height: 4),
              Text("Customer: ${data['customerName']}", style: const TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text("Requested Pickup: ${data['pickupTime'] ?? 'Asap'}")
            ])),
            Expanded(child: ListView.separated(itemCount: items.length, separatorBuilder: (_, __) => const Divider(), itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(title: Text(item['name'] ?? 'Item'), subtitle: Text("RM ${(item['price'] ?? 0).toDouble().toStringAsFixed(2)} x ${item['qty'] ?? 1}"), trailing: Text("RM ${((item['price'] ?? 0) * (item['qty'] ?? 1)).toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold)));
            })),
            Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, boxShadow: [const BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))]),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Total Amount", style: TextStyle(fontSize: 18, color: Colors.grey)), Text("RM ${(data['total'] ?? 0).toDouble().toStringAsFixed(2)}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFFFF324B)))]),
            ),
          ]);
        },
      ),
    );
  }
}

class _InventoryTab extends StatefulWidget {
  const _InventoryTab({Key? key}) : super(key: key);
  @override State<_InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<_InventoryTab> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final stockProvider = Provider.of<StockProvider>(context);
    final filtered = stockProvider.products.where((p) => p.name.toLowerCase().contains(_search.toLowerCase())).toList();
    return Column(children: [
      _searchBar(hint: 'Search products...', onChanged: (v) => setState(() => _search = v)),
      Expanded(child: ListView.separated(padding: const EdgeInsets.all(12), itemCount: filtered.length, separatorBuilder: (_, __) => const SizedBox(height: 12), itemBuilder: (_, i) => _productCard(context, filtered[i], stockProvider)))
    ]);
  }

  Widget _productCard(BuildContext context, dynamic p, StockProvider provider) {
    return Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)), Text(p.category, style: const TextStyle(color: Colors.black54)), const SizedBox(height: 8), _kv('Stock', '${p.stock}'), _kv('Price', p.price)])),
      PopupMenuButton<String>(onSelected: (sel) async { if (sel == 'delete') provider.deleteProduct(p.id); }, itemBuilder: (_) => [const PopupMenuItem(value: 'delete', child: Text('Delete'))], child: const Icon(Icons.more_vert)),
    ])));
  }
}

class _UsersTab extends StatefulWidget {
  const _UsersTab({Key? key}) : super(key: key);
  @override State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _searchBar(hint: 'Search users by email...', onChanged: (v) => setState(() => _search = v)),
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: AdminService.usersStream(), builder: (ctx, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snap.data!.docs.where((d) => d.data()['email']?.toString().contains(_search) ?? false).toList();
        return ListView.separated(padding: const EdgeInsets.all(12), itemCount: docs.length, separatorBuilder: (_,__) => const SizedBox(height: 12), itemBuilder: (_, i) => _userCard(docs[i]));
      }))
    ]);
  }
  Widget _userCard(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    return Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), child: ListTile(leading: CircleAvatar(child: Text(d.data()['name']?[0] ?? 'U')), title: Text(d.data()['name'] ?? 'User'), subtitle: Text(d.data()['email'] ?? '')));
  }
}

Widget _searchBar({required String hint, required ValueChanged<String> onChanged, VoidCallback? onFilterPressed, String? filterLabel}) {
  return Padding(padding: const EdgeInsets.all(12), child: Row(children: [
    Expanded(child: TextField(onChanged: onChanged, decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: hint, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)))),
    if (onFilterPressed != null) Padding(padding: const EdgeInsets.only(left: 8), child: OutlinedButton.icon(onPressed: onFilterPressed, icon: const Icon(Icons.filter_list), label: Text(filterLabel ?? 'Filter'))),
  ]));
}

Widget _pill(String label, {Color color = Colors.black87}) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)), child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)));
Widget _statusChip(OrderStatus s) => _pill(s.label, color: s.color);
Widget _kv(String k, String v) => Row(mainAxisSize: MainAxisSize.min, children: [Text('$k: ', style: const TextStyle(fontSize: 12)), Text(v, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))]);
Future<OrderStatus?> _selectStatus(BuildContext context, OrderStatus? cur) async {
  return showDialog<OrderStatus>(context: context, builder: (_) => SimpleDialog(title: const Text('Filter by status'), children: [
    SimpleDialogOption(onPressed: () => Navigator.pop(context, null), child: Row(children: [Icon(Icons.layers_outlined, color: Colors.blueGrey, size: 20), const SizedBox(width: 12), const Text('ALL ORDERS', style: TextStyle(fontWeight: FontWeight.bold)), const Spacer(), if (cur == null) const Icon(Icons.check, size: 18, color: Colors.green)])),
    const Divider(), ...OrderStatus.values.map((s) => SimpleDialogOption(onPressed: () => Navigator.pop(context, s), child: Row(children: [Icon(Icons.circle, color: s.color, size: 12), const SizedBox(width: 12), Text(s.label), const Spacer(), if (cur == s) const Icon(Icons.check, size: 18, color: Colors.green)]))).toList(),
  ]));
}