// lib/screens/products/adjust_stock_dialog.dart
import 'package:flutter/material.dart';
import 'product.dart';
import 'product_service.dart';

class AdjustStockDialog extends StatefulWidget {
  final Product product;
  final ProductService service;
  final VoidCallback onUpdated;

  const AdjustStockDialog({
    super.key,
    required this.product,
    required this.service,
    required this.onUpdated,
  });

  @override
  State<AdjustStockDialog> createState() => _AdjustStockDialogState();
}

class _AdjustStockDialogState extends State<AdjustStockDialog> {
  final deltaCtrl = TextEditingController();
  final reasonCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("Adjust Stock – ${widget.product.name}"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: deltaCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: "Delta"),
          ),
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(labelText: "Reason"),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: Navigator.of(context).pop, child: const Text("Cancel")),
        ElevatedButton(
          child: const Text("Apply"),
          onPressed: () async {
            await widget.service.adjustStock(
              productId: widget.product.id.toString(),
              delta: int.parse(deltaCtrl.text),
              reason: reasonCtrl.text,
            );
            widget.onUpdated();
            Navigator.pop(context);
          },
        ),
      ],
    );
  }
}
