import 'dart:async';
import 'dart:convert';

import 'package:exotic/core/env.dart';
import 'package:exotic/data/domains/homesrceen/homepage/homepage_caching_service.dart';
import 'package:exotic/data/repositories/homescreen/homepage/homepage.dart';
import 'package:exotic/utils/injection.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Admin-managed mobile screens (admin panel → Elements → panel "mobile").
///
/// Strategy: stale-while-revalidate.
///  * [cachedPage] returns the last saved copy instantly (no spinner on launch).
///  * [fetchPage] ALWAYS asks the server, so anything saved in the admin panel
///    shows up on the next open / tab switch / pull-to-refresh / app resume.
///
/// (Earlier the app only re-downloaded a screen when `x_pages.modified_at`
/// changed — but the API sends `updated_at`, and editing an element never
/// touches the page row, so saved changes never reached the app.)
class HomePageRepo extends IHomePageRepo {
  static const _timeout = Duration(seconds: 20);

  HomepageCachingService get _cache => getit<HomepageCachingService>();

  /// Last saved copy of a screen, or null.
  Map<String, dynamic>? cachedPage(String slug) {
    try {
      final c = _cache.getCachedHomepage(slug);
      final page = c?['page'];
      return page is Map ? Map<String, dynamic>.from(page) : null;
    } catch (_) {
      return null;
    }
  }

  /// Fresh copy from the server (also refreshes the offline cache).
  Future<Map<String, dynamic>> fetchPage(String slug) async {
    final uri = Uri.parse('$kLegacyApi/elements/page.php').replace(
      queryParameters: {'slug': slug},
    );
    final res = await http
        .get(uri, headers: const {'Cache-Control': 'no-cache', 'Accept': 'application/json'})
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Could not load this page (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map || decoded['success'] != true || decoded['page'] is! Map) {
      throw Exception('Could not load this page');
    }
    final page = Map<String, dynamic>.from(decoded['page'] as Map);
    final version = (decoded['version'] ?? '').toString();
    unawaited(_cache.cacheHomepage(slug, version.isEmpty ? '${res.body.hashCode}' : version, page));
    return page;
  }

  /// Kept for the interface: fresh data, falling back to the saved copy offline.
  @override
  Future<Map<String, dynamic>> getHomePageData({String slug = 'homepage'}) async {
    try {
      return await fetchPage(slug);
    } catch (e) {
      final cached = cachedPage(slug);
      if (cached != null) return cached;
      rethrow;
    }
  }

  /// Saved list of tabs (screens) — instant.
  Future<List<Map<String, dynamic>>> cachedTabs() => _cache.getCachedTabs();

  /// Tabs (screens) from the server, falling back to the saved list offline.
  @override
  Future<List<Map<String, dynamic>>> getHomepageTabsData() async {
    try {
      final res = await http
          .get(Uri.parse('$kLegacyApi/elements/pages.php'), headers: const {'Cache-Control': 'no-cache'})
          .timeout(_timeout);
      if (res.statusCode != 200) throw Exception('pages ${res.statusCode}');
      final decoded = jsonDecode(res.body);
      if (decoded is! Map || decoded['success'] != true || decoded['pages'] is! List) {
        throw Exception('pages: bad response');
      }
      final tabs = (decoded['pages'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      unawaited(_cache.cacheTabs(tabs));
      return tabs;
    } catch (e) {
      debugPrint('Homepage tabs: $e');
      final cached = await _cache.getCachedTabs();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }
}
