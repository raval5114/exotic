import 'package:exotic/core/api/api_client.dart';
import 'package:flutter/foundation.dart';

/// Extra product-page data from `GET /api/v1/catalog/product_extras.php`
/// (detail sections, offers, delivery, rating, policies, share link).
class ProductExtras {
  final List<DetailSection> sections;
  final List<ProductOffer> offers;
  final DeliveryInfo delivery;
  final double rating;
  final int ratingCount;
  final bool returnable;
  final bool replaceable;
  final bool cod;
  final String? warranty;
  final String shareUrl;

  const ProductExtras({
    required this.sections,
    required this.offers,
    required this.delivery,
    required this.rating,
    required this.ratingCount,
    required this.returnable,
    required this.replaceable,
    required this.cod,
    required this.warranty,
    required this.shareUrl,
  });

  factory ProductExtras.fromJson(Map<String, dynamic> j) {
    final rating = (j['rating'] as Map?) ?? const {};
    final pol = (j['policies'] as Map?) ?? const {};
    return ProductExtras(
      sections: ((j['sections'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => DetailSection.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.rows.isNotEmpty)
          .toList(),
      offers: ((j['offers'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => ProductOffer.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      delivery: DeliveryInfo.fromJson(
        Map<String, dynamic>.from((j['delivery'] as Map?) ?? const {}),
      ),
      rating: _d(rating['average']),
      ratingCount: _i(rating['count']),
      returnable: pol['returnable'] == true,
      replaceable: pol['replaceable'] == true,
      cod: pol['cod'] == true,
      warranty: (pol['warranty'] ?? '').toString().trim().isEmpty
          ? null
          : pol['warranty'].toString(),
      shareUrl: (j['share_url'] ?? '').toString(),
    );
  }
}

class DetailSection {
  final String title;
  final List<MapEntry<String, String>> rows;
  const DetailSection(this.title, this.rows);

  factory DetailSection.fromJson(Map<String, dynamic> j) => DetailSection(
        (j['title'] ?? '').toString(),
        ((j['rows'] as List?) ?? const [])
            .whereType<Map>()
            .map((r) => MapEntry(
                  (r['label'] ?? '').toString(),
                  (r['value'] ?? '').toString(),
                ))
            .where((e) => e.key.isNotEmpty && e.value.isNotEmpty)
            .toList(),
      );
}

class ProductOffer {
  final String code;
  final String type; // product | cart
  final String title;
  final String subtitle;
  final double saveAmount;
  final double? priceAfter;
  final double minPurchase;
  final String? validTill;

  const ProductOffer({
    required this.code,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.saveAmount,
    required this.priceAfter,
    required this.minPurchase,
    required this.validTill,
  });

  factory ProductOffer.fromJson(Map<String, dynamic> j) => ProductOffer(
        code: (j['code'] ?? '').toString(),
        type: (j['type'] ?? 'product').toString(),
        title: (j['title'] ?? '').toString(),
        subtitle: (j['subtitle'] ?? '').toString(),
        saveAmount: _d(j['save_amount']),
        priceAfter: j['price_after'] == null ? null : _d(j['price_after']),
        minPurchase: _d(j['min_purchase']),
        validTill: j['valid_till']?.toString(),
      );
}

class DeliveryInfo {
  final bool free;
  final double charge;
  final String label;
  final String? dateText;
  final String? pincode;
  final String? city;
  final String? name;
  final bool unserviceable;
  final double? expressCharge;
  final String? expressDateText;

  const DeliveryInfo({
    required this.free,
    required this.charge,
    required this.label,
    this.dateText,
    this.pincode,
    this.city,
    this.name,
    this.unserviceable = false,
    this.expressCharge,
    this.expressDateText,
  });

  factory DeliveryInfo.fromJson(Map<String, dynamic> j) {
    final exp = j['express'] is Map ? Map<String, dynamic>.from(j['express']) : null;
    return DeliveryInfo(
      free: j['free'] != false,
      charge: _d(j['charge']),
      label: (j['label'] ?? 'FREE delivery').toString(),
      dateText: j['date_text']?.toString(),
      pincode: j['pincode']?.toString(),
      city: j['city']?.toString(),
      name: j['name']?.toString(),
      unserviceable: j['unserviceable'] == true,
      expressCharge: exp == null ? null : _d(exp['charge']),
      expressDateText: exp?['date_text']?.toString(),
    );
  }
}

double _d(dynamic v) => double.tryParse('${v ?? 0}') ?? 0;
int _i(dynamic v) => int.tryParse('${v ?? 0}') ?? 0;

/// Fetches and caches [ProductExtras] per product + variant (5 min).
class ProductExtrasRepository {
  ProductExtrasRepository._();
  static final ProductExtrasRepository instance = ProductExtrasRepository._();

  final Map<String, (DateTime, ProductExtras)> _cache = {};
  final Map<String, Future<ProductExtras?>> _inFlight = {};

  Future<ProductExtras?> load(int productId, {int variantId = 0}) {
    if (productId <= 0) return Future.value(null);
    final key = '$productId:$variantId';
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < const Duration(minutes: 5)) {
      return Future.value(hit.$2);
    }
    return _inFlight[key] ??= () async {
      try {
        final res = await ApiClient.instance.get(
          'catalog/product_extras.php',
          query: {'id': productId, if (variantId > 0) 'variant_id': variantId},
        );
        final data = res['data'];
        if (data is Map) {
          final extras = ProductExtras.fromJson(Map<String, dynamic>.from(data));
          _cache[key] = (DateTime.now(), extras);
          return extras;
        }
      } catch (e) {
        debugPrint('product_extras: $e');
      } finally {
        _inFlight.remove(key);
      }
      return null;
    }();
  }
}

/// "₹1,299" / "₹147" — no ".0", Indian grouping.
String formatRupee(num v) {
  final whole = v == v.roundToDouble();
  final s = whole ? v.round().toString() : v.toStringAsFixed(2);
  final parts = s.split('.');
  var n = parts[0];
  final neg = n.startsWith('-');
  if (neg) n = n.substring(1);
  if (n.length > 3) {
    final last3 = n.substring(n.length - 3);
    var rest = n.substring(0, n.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    n = '${groups.join(',')},$last3';
  }
  return '${neg ? '-' : ''}₹$n${parts.length > 1 ? '.${parts[1]}' : ''}';
}
