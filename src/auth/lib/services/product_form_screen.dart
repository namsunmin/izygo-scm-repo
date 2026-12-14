import 'package:flutter/material.dart';
import 'product.dart';
import '../services/product_service.dart';
import '../services/app_button.dart';

class ProductFormScreen extends StatefulWidget {
  final ProductService service;
  final Product? product;

  const ProductFormScreen({
    super.key,
    required this.service,
    this.product,
  });

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController nameCtrl;
  late TextEditingController priceCtrl;
  late TextEditingController categoryCtrl;
  late TextEditingController reorderCtrl;

  bool loading = false;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.product?.name);
    priceCtrl =
        TextEditingController(text: widget.product?.price.toString());
    categoryCtrl =
        TextEditingController(text: widget.product?.category);
    reorderCtrl =
        TextEditingController(text: widget.product?.reorder.toString());
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.product != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? "Edit Product" : "Add Product"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _field(nameCtrl, "Name"),
              _field(priceCtrl, "Price", number: true),
              _field(categoryCtrl, "Category"),
              _field(reorderCtrl, "Reorder Level", number: true),
              const SizedBox(height: 24),
              AppButton(
                label: isEdit ? "Update" : "Create",
                loading: loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType:
            number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) =>
            v == null || v.isEmpty ? "Required" : null,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      if (widget.product == null) {
        // --- CREATE NEW PRODUCT ---
        await widget.service.createProduct(
          name: nameCtrl.text,
          price: double.tryParse(priceCtrl.text) ?? 0.0,
          category: categoryCtrl.text,
          // Now this works because we updated product_service.dart!
          reorder: int.tryParse(reorderCtrl.text) ?? 0,
        );
      } else {
        // --- UPDATE EXISTING PRODUCT ---
        // We create a NEW object because the old one is 'final' (immutable)
        final updatedProduct = Product(
          id: widget.product!.id,
          name: nameCtrl.text,
          // Handle price as string or double depending on your model.
          // Based on your product.dart, price is a String ('RM...'), but API might want number.
          // Adjust based on your backend.
          price: priceCtrl.text,
          stock: widget.product!.stock, // Keep existing stock
          category: categoryCtrl.text,
          imagePath: widget.product!.imagePath, // Keep existing image
          reorder: int.tryParse(reorderCtrl.text) ?? 0,
        );

        await widget.service.updateProduct(updatedProduct);
      }

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }
}
