import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/cart_provider.dart';
import '../services/stock.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  List<String> _generateTimeSlots() {
    DateTime now = DateTime.now();
    int openingHour = 11;
    int closingHour = 23;

    if (now.hour >= closingHour) {
      return ["Closed - Opens tomorrow at 11:00"];
    }

    List<String> slots = ["As soon as possible"];
    DateTime start;

    if (now.hour < openingHour) {
      start = DateTime(now.year, now.month, now.day, openingHour, 0);
    } else {
      int minute = (now.minute / 15).ceil() * 15;
      if (minute == 60) {
        start = DateTime(now.year, now.month, now.day, now.hour + 1, 0);
      } else {
        start = DateTime(now.year, now.month, now.day, now.hour, minute);
      }
    }

    for (int i = 0; i < 48; i++) {
      DateTime slot = start.add(Duration(minutes: i * 15));
      if (slot.hour >= closingHour && slot.minute > 0 || slot.hour > closingHour) {
        break;
      }
      if (slot.isAfter(now) || (slot.hour == openingHour && now.hour < openingHour)) {
        String hour = slot.hour.toString().padLeft(2, '0');
        String min = slot.minute.toString().padLeft(2, '0');
        slots.add("$hour:$min");
      }
    }
    return slots;
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        title: const Text('My Cart', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: cart.items.isEmpty
          ? const Center(child: Text('Your cart is empty 🛒', style: TextStyle(fontSize: 18, color: Colors.grey)))
          : Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: cart.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 15),
              itemBuilder: (context, index) {
                final cartItem = cart.items[index];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(cartItem.product.imagePath, width: 70, height: 70, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(cartItem.product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(cartItem.product.price, style: const TextStyle(color: Color(0xFFFF324B), fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(icon: const Icon(Icons.remove), onPressed: () => cart.decreaseQuantity(cartItem)),
                          Text('${cartItem.quantity}'),
                          IconButton(icon: const Icon(Icons.add, color: Color(0xFFFF324B)), onPressed: () => cart.addToCart(cartItem.product)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(25),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 20)],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontSize: 18, color: Colors.grey)),
                    Text('RM${cart.totalPrice.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: cart.selectedPickupTime,
                  decoration: InputDecoration(
                    labelText: "Select Pickup Time",
                    prefixIcon: const Icon(Icons.access_time),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _generateTimeSlots().map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (val) {
                    if (val != null && !val.contains("Closed")) {
                      cart.setPickupTime(val);
                    }
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF324B),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                    ),
                    onPressed: (cart.items.isEmpty || cart.selectedPickupTime.contains("Closed"))
                        ? null
                        : () async {
                      final stockProvider = context.read<StockProvider>();
                      await cart.checkout(stockProvider);
                      if (context.mounted) {
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            title: const Text('Order Successful'),
                            content: const Text('Order placed, please check app when items are ready to be collected'),
                            actions: [TextButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text('OK'))],
                          ),
                        );
                      }
                    },
                    child: const Text('Checkout', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}