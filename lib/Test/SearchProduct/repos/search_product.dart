import 'dart:convert';
import 'package:exotic/data/repositories/searchProductPage/searchProductPage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class SearchProductTesingService extends ISearchProductRepo {
  static const String _baseUrl =
      "https://xotic.in/api/search-suggestions-mobile.php";

  @override
  Future<List<String>> fetchDiscoverData() {
    throw UnimplementedError();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchPopularData() {
    throw UnimplementedError();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchRecentData() {
    throw UnimplementedError();
  }

  @override
  Future<Map<String, dynamic>> searchProduct(String query) async {
    // Empty query → default suggestions (popular, categories, brands, trending);
    // otherwise suggestions matching the typed text.
    try {
      final q = query.trim();
      final uri = q.isEmpty
          ? Uri.parse(_baseUrl)
          : Uri.parse(_baseUrl).replace(queryParameters: {'q': q, 'limit': '20'});
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      debugPrint('search-suggestions HTTP ${response.statusCode}');
    } catch (e) {
      debugPrint('search-suggestions error: $e');
    }
    throw Exception('Could not load search results. Please check your internet and try again.');
  }

  @override
  Future<Map<String, dynamic>> fetchSearchSuggestions() async {
    // Return empty for testing or rely on searchProduct depending on the implementation
    return searchProduct('');
  }
}
