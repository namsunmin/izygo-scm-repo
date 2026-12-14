// lib/screens/products/product_list_screen.dart
import 'package:flutter/material.dart';
import 'product.dart';
import 'product_service.dart';
import 'adjust_stock_dialog.dart';

class ProductListScreen extends StatefulWidget {
  final ProductService service;

  const ProductListScreen({super.key, required this.service});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  late Future<List<Product>> products;

  @override
  void initState() {
    super.initState();
    products = widget.service.fetchProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Products")),
      body: FutureBuilder<List<Product>>(
        future: products,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, i) {
              final p = snapshot.data![i];

              return ListTile(
                title: Text(p.name),
                subtitle: Text("Stock: ${p.stock}"),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => AdjustStockDialog(
                      product: p,
                      service: widget.service,
                      onUpdated: () {
                        setState(() {
                          products = widget.service.fetchProducts();
                        });
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
