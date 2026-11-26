import 'dart:async';

import 'package:exotic/core/api/api_client.dart';
import 'package:flutter/foundation.dart';

import 'ad_models.dart';

/// Pages the ads server accepts.
const kAdPages = {'homepage', 'category', 'product', 'search', 'cart', 'checkout', 'brand'};

/// Talks to `/api/v1/ads/*`.
///
/// * Slots are cached in memory (3 min) and concurrent requests for the same
///   slot share one network call, so remounts / tab swipes are free.
/// * Impressions are queued, de-duplicated per app session and sent in batches.
/// * Clicks are fire-and-forget; billing and conversions happen on the server.
class AdsRepository {
  AdsRepository._();
  static final AdsRepository instance = AdsRepository._();

  static const _ttl = Duration(minutes: 3);
  static const _errorTtl = Duration(seconds: 30);
  static const _flushDelay = Duration(seconds: 1);
  static const _flushAt = 10;
  static const _maxPerCall = 30;
  static const _clickTimeout = Duration(seconds: 8);

  final Map<String, _CacheEntry> _cache = {};
  final Map<String, Future<AdSlotResult>> _inFlight = {};

  final Set<String> _seenTokens = {};
  final Map<String, List<String>> _impressionQueue = {}; // screen -> tokens
  Timer? _flushTimer;

  static String slotKey({
    required String page,
    required String position,
    int? categoryId,
    String? keyword,
    int? excludeProductId,
    int limit = 4,
  }) =>
      [
        page,
        position,
        (categoryId ?? 0) > 0 ? categoryId : '',
        (keyword ?? '').trim().toLowerCase(),
        (excludeProductId ?? 0) > 0 ? excludeProductId : '',
        limit,
      ].join('|');

  /// Cached result for a slot, if still fresh (lets the widget render
  /// synchronously on remount without any animation).
  AdSlotResult? peek(String key) {
    final e = _cache[key];
    if (e == null || e.expired) return null;
    return e.result;
  }

  Future<AdSlotResult> fetchSlot({
    required String page,
    required String position,
    int? categoryId,
    String? keyword,
    int? excludeProductId,
    int limit = 4,
  }) {
    final p = page.trim().toLowerCase();
    final pos = position.trim().toLowerCase();
    if (!kAdPages.contains(p) || pos.isEmpty) {
      return Future.value(AdSlotResult.empty);
    }
    final lim = limit.clamp(1, 10);
    final kw = (keyword ?? '').trim();
    final key = slotKey(
      page: p,
      position: pos,
      categoryId: categoryId,
      keyword: kw,
      excludeProductId: excludeProductId,
      limit: lim,
    );

    final cached = peek(key);
    if (cached != null) return Future.value(cached);
    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = _load(
      key: key,
      query: {
        'page': p,
        'position': pos,
        if ((categoryId ?? 0) > 0) 'category_id': categoryId,
        if (kw.isNotEmpty) 'keyword': kw.length > 80 ? kw.substring(0, 80) : kw,
        if ((excludeProductId ?? 0) > 0) 'exclude_product_id': excludeProductId,
        'limit': lim,
      },
    );
    _inFlight[key] = future;
    return future;
  }

  Future<AdSlotResult> _load({required String key, required Map<String, dynamic> query}) async {
    try {
      final res = await ApiClient.instance.get('ads/slot.php', query: query);
      final result = AdSlotResult.fromJson(res['data']);
      _cache[key] = _CacheEntry(result, _ttl);
      return result;
    } catch (e) {
      debugPrint('Ads: slot $key failed: $e');
      _cache[key] = _CacheEntry(AdSlotResult.empty, _errorTtl);
      return AdSlotResult.empty;
    } finally {
      _inFlight.remove(key);
    }
  }

  /// Drops cached slots (e.g. after login/logout or pull-to-refresh).
  void clearCache() => _cache.clear();

  // ── Impressions ──────────────────────────────────────────────────────────

  /// Queue an ad that was really seen. Each token is reported once per session.
  void reportImpression(String token, {required String screen}) {
    if (token.isEmpty || !_seenTokens.add(token)) return;
    (_impressionQueue[screen] ??= []).add(token);
    final queued = _impressionQueue.values.fold<int>(0, (n, l) => n + l.length);
    if (queued >= _flushAt) {
      flushImpressions();
    } else {
      _flushTimer ??= Timer(_flushDelay, flushImpressions);
    }
  }

  void flushImpressions() {
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_impressionQueue.isEmpty) return;
    final batches = Map<String, List<String>>.from(_impressionQueue);
    _impressionQueue.clear();
    batches.forEach((screen, tokens) {
      for (var i = 0; i < tokens.length; i += _maxPerCall) {
        final chunk = tokens.sublist(i, (i + _maxPerCall).clamp(0, tokens.length));
        unawaited(_sendImpressions(chunk, screen));
      }
    });
  }

  Future<void> _sendImpressions(List<String> tokens, String screen) async {
    try {
      await ApiClient.instance.post('ads/impressions.php', body: {'tokens': tokens, 'screen': screen});
    } catch (e) {
      // Not retried: a lost impression is better than a double count.
      debugPrint('Ads: impressions failed: $e');
    }
  }

  // ── Clicks ───────────────────────────────────────────────────────────────

  /// Fire-and-forget. Never await this before navigating.
  void reportClick(String token, {required String screen}) {
    if (token.isEmpty) return;
    unawaited(() async {
      try {
        await ApiClient.instance
            .post('ads/click.php', body: {'token': token, 'screen': screen})
            .timeout(_clickTimeout);
      } catch (e) {
        debugPrint('Ads: click failed: $e');
      }
    }());
  }
}

class _CacheEntry {
  final AdSlotResult result;
  final DateTime expiresAt;
  _CacheEntry(this.result, Duration ttl) : expiresAt = DateTime.now().add(ttl);
  bool get expired => DateTime.now().isAfter(expiresAt);
}
