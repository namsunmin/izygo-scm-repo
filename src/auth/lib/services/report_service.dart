import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/api_config.dart';
import 'product.dart';
import 'api_client.dart';

class ReportService {
  final ApiClient api;

  ReportService(this.api);

  /* --------------------------------
     Low-stock report (JSON)
     -------------------------------- */
  Future<List<Product>> fetchLowStock({
    int threshold = 5,
  }) async {
    final res = await api.get(
      "${ApiConfig.baseUrl}/admin/reports/low-stock?threshold=$threshold",
    );

    if (res.statusCode != 200) {
      throw Exception("Failed to load low-stock report");
    }

    final List data = jsonDecode(res.body);

    return data.map((e) {
      // API may return partial product data
      return Product(
        id: e['id'].toString(),
        name: e['name'],
        price:'RM0.00',
        stock: e['quantity'],
        reorder: threshold,
        category: e['category'] ?? 'Other',
        imagePath: 'assets/images/default.png',
      );
    }).toList();
  }

  /* --------------------------------
     Download CSV report (Excel-ready)
     -------------------------------- */
  Future<File> downloadLowStockCsv() async {
    final uri =
        Uri.parse("${ApiConfig.baseUrl}/admin/reports/low-stock.csv");

    final request = http.Request("GET", uri);
    request.headers.addAll(api.headers);

    final response = await request.send();

    if (response.statusCode != 200) {
      throw Exception("CSV download failed");
    }

    final bytes = await response.stream.toBytes();

    final dir = await getApplicationDocumentsDirectory();
    final file = File("${dir.path}/low_stock_report.csv");

    return file.writeAsBytes(bytes);
  }
}
