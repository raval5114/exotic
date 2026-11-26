import 'package:exotic/core/api/api_client.dart';

Map<String, dynamic>? _map(dynamic v) =>
    v is Map ? v.map((k, val) => MapEntry('$k', val)) : null;

String? _nonEmpty(dynamic v) {
  final s = asString(v).trim();
  return (s.isEmpty || s.toLowerCase() == 'null') ? null : s;
}

/// Where a tap on an ad should lead.
class AdTarget {
  final String type; // product | brand | url | none
  final int productId;
  final int brandId;
  final String brandName;
  final String url;

  const AdTarget({
    this.type = 'none',
    this.productId = 0,
    this.brandId = 0,
    this.brandName = '',
    this.url = '',
  });

  factory AdTarget.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const AdTarget();
    return AdTarget(
      type: asString(j['type'], 'none').toLowerCase(),
      productId: asInt(j['product_id']),
      brandId: asInt(j['brand_id']),
      brandName: asString(j['brand_name']).trim(),
      url: asString(j['url']).trim(),
    );
  }
}

class AdProduct {
  final int id;
  final String name;
  final String? image;
  final double mrp;
  final double price;
  final int discountPercent;

  const AdProduct({
    required this.id,
    required this.name,
    this.image,
    this.mrp = 0,
    this.price = 0,
    this.discountPercent = 0,
  });

  static AdProduct? fromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    final id = asInt(j['id']);
    if (id <= 0) return null;
    final mrp = asDouble(j['mrp']);
    final price = asDouble(j['price'], mrp);
    var off = asInt(j['discount_percent']);
    if (off <= 0 && mrp > 0 && price > 0 && price < mrp) {
      off = ((mrp - price) / mrp * 100).round();
    }
    return AdProduct(
      id: id,
      name: asString(j['name']).trim(),
      image: _nonEmpty(j['image']),
      mrp: mrp,
      price: price > 0 ? price : mrp,
      discountPercent: off.clamp(0, 99),
    );
  }
}

class AdBanner {
  final int id;
  final String image;
  final int width;
  final int height;
  final String title;
  final String brandName;

  const AdBanner({
    required this.id,
    required this.image,
    this.width = 0,
    this.height = 0,
    this.title = '',
    this.brandName = '',
  });

  /// Width / height of the creative; falls back to 16:5 when unknown or absurd.
  double get aspectRatio {
    if (width > 0 && height > 0) {
      final r = width / height;
      if (r >= 0.8 && r <= 6) return r;
    }
    return 16 / 5;
  }

  static AdBanner? fromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    final img = _nonEmpty(j['image_mobile']) ?? _nonEmpty(j['image']) ?? _nonEmpty(j['image_desktop']);
    if (img == null) return null;
    return AdBanner(
      id: asInt(j['id']),
      image: img,
      width: asInt(j['width']),
      height: asInt(j['height']),
      title: asString(j['title']).trim(),
      brandName: asString(j['brand_name']).trim(),
    );
  }
}

/// One ad returned by `ads/slot.php`.
class SponsoredAd {
  final String type; // product | banner
  final String token;
  final int campaignId;
  final String campaignName;
  final String sellerName;
  final String label;
  final AdProduct? product;
  final AdBanner? banner;
  final AdTarget target;

  const SponsoredAd({
    required this.type,
    required this.token,
    this.campaignId = 0,
    this.campaignName = '',
    this.sellerName = '',
    this.label = 'Sponsored',
    this.product,
    this.banner,
    this.target = const AdTarget(),
  });

  bool get isBanner => type == 'banner';

  /// Name used for accessibility and analytics.
  String get displayName {
    if (product != null && product!.name.isNotEmpty) return product!.name;
    if (banner != null) {
      if (banner!.title.isNotEmpty) return banner!.title;
      if (banner!.brandName.isNotEmpty) return banner!.brandName;
    }
    return campaignName;
  }

  /// Returns null for malformed entries so the UI never has to guard.
  static SponsoredAd? fromJson(dynamic raw) {
    final j = _map(raw);
    if (j == null) return null;
    final token = asString(j['token']).trim();
    if (token.isEmpty) return null;
    final type = asString(j['type']).toLowerCase();
    final product = AdProduct.fromJson(_map(j['product']));
    final banner = AdBanner.fromJson(_map(j['banner']));
    var target = AdTarget.fromJson(_map(j['target']));
    if (type == 'product') {
      if (product == null) return null;
      if (target.type != 'product' || target.productId <= 0) {
        target = AdTarget(type: 'product', productId: product.id);
      }
    } else if (type == 'banner') {
      if (banner == null) return null;
    } else {
      return null;
    }
    final label = asString(j['label']).trim();
    return SponsoredAd(
      type: type,
      token: token,
      campaignId: asInt(j['campaign_id']),
      campaignName: asString(j['campaign_name']).trim(),
      sellerName: asString(j['seller_name']).trim(),
      label: label.isEmpty ? 'Sponsored' : label,
      product: product,
      banner: banner,
      target: target,
    );
  }
}

class AdPlacement {
  final int id;
  final String page;
  final String position;
  final String adType;
  final String title;

  const AdPlacement({
    required this.id,
    this.page = '',
    this.position = '',
    this.adType = '',
    this.title = 'Sponsored',
  });

  static AdPlacement? fromJson(dynamic raw) {
    final j = _map(raw);
    if (j == null) return null;
    final t = asString(j['title']).trim();
    return AdPlacement(
      id: asInt(j['id']),
      page: asString(j['page']),
      position: asString(j['position']),
      adType: asString(j['ad_type']),
      title: t.isEmpty ? 'Sponsored' : t,
    );
  }
}

/// Result of one slot request.
class AdSlotResult {
  final AdPlacement? placement;
  final List<SponsoredAd> ads;

  const AdSlotResult({this.placement, this.ads = const []});

  static const empty = AdSlotResult();

  bool get isEmpty => ads.isEmpty;

  factory AdSlotResult.fromJson(dynamic data) {
    final j = _map(data);
    if (j == null) return empty;
    final list = j['ads'] is List ? j['ads'] as List : const [];
    final seen = <String>{};
    final ads = <SponsoredAd>[];
    for (final raw in list) {
      final ad = SponsoredAd.fromJson(raw);
      if (ad != null && seen.add(ad.token)) ads.add(ad);
    }
    return AdSlotResult(placement: AdPlacement.fromJson(j['placement']), ads: ads);
  }
}
