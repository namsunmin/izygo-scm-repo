import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'api_client.dart';
import '../config/api_config.dart';

class LowStockScreen extends StatelessWidget {
  final ApiClient api;

  const LowStockScreen({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("Low Stock Report"),
          actions: [
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: 'Export CSV',
              onPressed: () => _exportCsv(context),
            )
          ]
      ),
      body: FutureBuilder<http.Response>(
        future: api.get("${ApiConfig.baseUrl}/admin/reports/low-stock"),
        builder: (context, snapshot) {
          // Loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error
          if (snapshot.hasError) {
            return const Center(
              child: Text("Failed to load low stock report"),
            );
          }

          // No data
          if (!snapshot.hasData) {
            return const Center(child: Text("No data available"));
          }

          final List items = jsonDecode(snapshot.data!.body);

          // Empty list
          if (items.isEmpty) {
            return const Center(child: Text("No low stock items 🎉"));
          }

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => ListTile(
              title: Text(items[i]['name'].toString()),
              trailing: Text(
                "Qty: ${items[i]['quantity']}",
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _exportCsv(BuildContext context) async {
    try {
      final res = await api.get("${ApiConfig.baseUrl}/admin/reports/low-stock");
      final List items = jsonDecode(res.body);
      if (items.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data to export')));
        }
        return;
      }

      List<List<dynamic>> rows = [];
      rows.add(["Name", "Quantity"]); // Header
      for (var item in items) {
        rows.add([item['name'], item['quantity']]);
      }

      String csv = const ListToCsvConverter().convert(rows);

      final directory = await getApplicationDocumentsDirectory();
      final path = "${directory.path}/low_stock_report.csv";
      final file = File(path);
      await file.writeAsString(csv);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Exported to $path')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }
}
