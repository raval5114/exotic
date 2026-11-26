import 'package:exotic/features/ads/sponsored_slot.dart';
import 'package:flutter/material.dart';

export 'package:exotic/features/ads/sponsored_slot.dart' show SponsoredSlot;

/// Backwards-compatible wrapper around [SponsoredSlot] so older screens keep
/// compiling. New code should use [SponsoredSlot] directly.
class AdBlock extends StatelessWidget {
  final String page;
  final String position;
  final int? categoryId;
  final String? keyword;
  final int? excludeProductId;
  final int limit;

  const AdBlock({
    super.key,
    required this.page,
    required this.position,
    this.categoryId,
    this.keyword,
    this.excludeProductId,
    this.limit = 3,
  });

  @override
  Widget build(BuildContext context) {
    return SponsoredSlot(
      page: page == 'product-grid' ? 'search' : page,
      position: position,
      categoryId: categoryId,
      keyword: keyword,
      excludeProductId: excludeProductId,
      limit: limit,
    );
  }
}
