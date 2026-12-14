import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/stock.dart';
import '../services/product.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final stock = context.watch<StockProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text("Manage Products")),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => _showProductDialog(context, null),
      ),
      body: ListView.builder(
        itemCount: stock.products.length,
        itemBuilder: (context, index) {
          final product = stock.products[index];
          return ListTile(
            leading: Image.asset(
              product.imagePath,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (c, o, s) => const Icon(Icons.image_not_supported),
            ),
            title: Text(product.name),
            subtitle: Text(
              "Stock: ${product.stock} | ${product.category} | ${product.price}",
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => stock.deleteProduct(product.id),
            ),
            onTap: () => _showProductDialog(context, product),
          );
        },
      ),
    );
  }

  void _showProductDialog(BuildContext context, Product? product) {
    final stock = Provider.of<StockProvider>(context, listen: false);
    final isEditing = product != null;

    final nameCtrl = TextEditingController(text: product?.name ?? "");
    
    // Helper to strip "RM" for editing
    String initialPrice = "0.00";
    if (product != null) {
      initialPrice = product.price.replaceAll('RM', '').trim();
    }
    
    final priceCtrl = TextEditingController(text: initialPrice);
    final stockCtrl =
        TextEditingController(text: (product?.stock ?? 0).toString());
    final imgCtrl = TextEditingController(
        text: product?.imagePath ?? "assets/images/default.png");

    // categories without "All Items"
    final availableCategories =
        stock.categories.where((c) => c != "All Items").toList();
    
    String selectedCategory = product?.category ?? "Other";
    if (availableCategories.isNotEmpty && !availableCategories.contains(selectedCategory)) {
       // If current category is invalid or "Other" not in list (though "Other" is usually not in categories list if it's strict),
       // default to first available.
       if (availableCategories.contains(product?.category)) {
          selectedCategory = product!.category;
       } else {
          selectedCategory = availableCategories.first;
       }
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(isEditing ? "Edit Product" : "Add Product"),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: "Name"),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    decoration:
                        const InputDecoration(labelText: "Price (e.g. 4.90)"),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: stockCtrl,
                    decoration: const InputDecoration(labelText: "Stock"),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: "Category",
                      border: OutlineInputBorder(),
                    ),
                    items: availableCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => selectedCategory = v!),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: imgCtrl,
                    decoration: const InputDecoration(
                      labelText: "Image Path (e.g. assets/images/milk.jpg)",
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () {
                  final parsedPriceVal = double.tryParse(
                        priceCtrl.text.replaceAll(RegExp(r'[^0-9.]'), ''),
                      ) ??
                      0.0;
                  // Format back to String "RM4.90"
                  final priceString = "RM${parsedPriceVal.toStringAsFixed(2)}";
                  
                  final parsedStock = int.tryParse(stockCtrl.text) ?? 0;

                      if (isEditing) {
                      // NEW CODE: We pass the ID first, then a Map {} of the data
                      stock.updateProduct(
                      product!.id,
                      {
                      'name': nameCtrl.text.trim(),
                      'price': priceString,
                      'stock': parsedStock,
                      'category': selectedCategory,
                      'imagePath': imgCtrl.text.trim(),
                      'reorder': product!.reorder, // Uses the existing reorder value
                      },
                      );

                  } else {
                    stock.addProduct(
                      Product(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        name: nameCtrl.text.trim(),
                        price: priceString,
                        stock: parsedStock,
                        reorder: 0,
                        category: selectedCategory,
                        imagePath: imgCtrl.text.trim(),
                      ),
                    );
                  }
                  Navigator.pop(ctx);
                },
                child: const Text("Save"),
              ),
            ],
          );
        },
      ),
    );
  }
}
