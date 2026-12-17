import 'api_cache.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

class ProductService {
  static Future<String?> ingredient(String code, {http.Client? client}) async {
    final text = code.trim();
    // Only send retail codes to Open Food Facts. QR text stays on the device.
    if (!RegExp(r'^(?:[0-9]{8}|[0-9]{12,14})$').hasMatch(text)) {
      if (text.isEmpty ||
          text.length > 100 ||
          text.contains('://') ||
          RegExp(r'^[0-9]+$').hasMatch(text)) {
        return null;
      }
      return text;
    }
    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$text.json',
      {'fields': 'product_name_pt,product_name'},
    );
    const headers = {
      'User-Agent': 'PlatedSME/2.0 (Android; github.com/CuriousNoodlester/project2-recipe-app-daniil-kachkovskyy)',
    };
    final response =
        await (client == null
                ? ApiCache.shared.get(uri, headers: headers)
                : client.get(uri, headers: headers))
            .timeout(const Duration(seconds: 8));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    final product = jsonDecode(utf8.decode(response.bodyBytes))['product'];
    if (product is Map) {
      for (final field in ['product_name_pt', 'product_name']) {
        final value = product[field];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
    }
    return null;
  }
}
