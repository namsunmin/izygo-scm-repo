// lib/services/api_client.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  final String token;

  ApiClient(this.token);

  Map<String, String> get headers => {
    "Authorization": "Bearer $token",
    "Content-Type": "application/json",
  };

  Future<http.Response> get(String path) {
    return http.get(Uri.parse(path), headers: headers);
  }

  Future<http.Response> post(String path, Map body) {
    return http.post(
      Uri.parse(path),
      headers: headers,
      body: jsonEncode(body),
    );
  }
}
