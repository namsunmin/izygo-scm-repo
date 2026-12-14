import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/cart_provider.dart';
import '../services/stock.dart';
import 'models.dart';
import 'firestore_repos.dart';

class CheckoutPage extends StatelessWidget {
  const CheckoutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final items = cart.items;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, i) {
                final c = items[i];
                final priceString = c.product.price.replaceAll(RegExp(r'[^0-9.]'), '');
                final unit = double.tryParse(priceString) ?? 0.0;
                final subtotal = unit * c.quantity;
                return ListTile(
                  title: Text(c.product.name),
                  subtitle: Text('x${c.quantity}   ${c.product.price}'),
                  trailing: Text('RM ${subtotal.toStringAsFixed(2)}'),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Selected Pickup: ${cart.selectedPickupTime}",
                    style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Text(
                  'Total: RM ${cart.totalPrice.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: items.isEmpty ? null : () => _placeOrder(context),
                  child: const Text('Place Order'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _placeOrder(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final cart = context.read<CartProvider>();
    final repo = FirestoreRepos();

    final orderItems = cart.items.map((c) {
      final priceString = c.product.price.replaceAll(RegExp(r'[^0-9.]'), '');
      return OrderItem(
        productId: c.product.id,
        name: c.product.name,
        price: double.tryParse(priceString) ?? 0.0,
        qty: c.quantity,
      );
    }).toList();

    try {
      // Passes pickupTime from CartProvider to the updated createOrder method
      await repo.createOrder(
        userId: user.uid,
        customerName: user.displayName ?? user.email ?? 'Customer',
        items: orderItems,
        pickupTime: cart.selectedPickupTime,
      );

      final stock = context.read<StockProvider>();
      cart.checkout(stock);

      if (context.mounted) {
        // Pop-up Bubble Style Notification
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Order Placed'),
            content: const Text('Order placed, please check app when items are ready to be collected'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx); // Close Dialog
                  Navigator.pop(context); // Go back to Home
                },
                child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Error"),
            content: Text(e.toString()),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK"))],
          ),
        );
      }
    }
  }
}