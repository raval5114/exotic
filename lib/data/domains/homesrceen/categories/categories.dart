import 'dart:async';
import 'dart:convert';

import 'package:exotic/core/env.dart';
import 'package:exotic/data/mock/mock_categories.dart';
import 'package:exotic/data/repositories/homescreen/categories.dart/categories.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CategoriesRepo extends ICategoriesRepo {
  /// True while the app is showing the sample categories (live list empty / unreachable).
  static bool usingMock = false;

  /// Live categories from the admin panel. If the server has none yet (or is
  /// unreachable) the sample tree is returned instead, so the screen is never
  /// empty. Real categories replace it automatically once they exist.
  @override
  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final res = await http
          .get(Uri.parse('$kLegacyApi/fetch_category.php'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final list = decoded is Map && decoded['data'] is List
            ? (decoded['data'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
            : <Map<String, dynamic>>[];
        if (list.isNotEmpty) {
          usingMock = false;
          return list;
        }
        debugPrint('Categories: live list is empty → showing sample categories');
      } else {
        debugPrint('Categories: HTTP ${res.statusCode} → showing sample categories');
      }
    } catch (e) {
      debugPrint('Categories: $e → showing sample categories');
    }
    usingMock = true;
    return mockCategories();
  }
}
