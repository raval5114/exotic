
import 'dart:convert';

import 'package:exotic/controllers/Homescreen/widgets/homepageItemShowingSection.dart';
import 'package:exotic/controllers/products/shared/ProductDetailsComponent.dart';
import 'package:exotic/controllers/products/shared/productVariantComponet.dart';
import 'package:exotic/controllers/products/shared/src/productImageCarousel.dart';
import 'package:exotic/features/product/product_extras.dart';
import 'package:exotic/features/product/product_page_widgets.dart';
import 'package:exotic/features/product/product_reviews_screen.dart';
import 'package:exotic/data/providers/address_provider.dart';
import 'package:exotic/data/providers/interaction_provider.dart';
import 'package:exotic/data/providers/product_provider.dart';
import 'package:exotic/data/models/product_orignal.dart';
import 'package:exotic/features/ads/sponsored_slot.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ProductScreenComponent extends StatefulWidget {
  const ProductScreenComponent({super.key});

  @override
  State<ProductScreenComponent> createState() => _ProductScreenComponentState();
}

class _ProductScreenComponentState extends State<ProductScreenComponent> {
  String _extrasKey = '';
  Future<ProductExtras?>? _extras;

  Future<ProductExtras?> _extrasFor(int pid, int vid) {
    final key = '$pid:$vid';
    if (key != _extrasKey || _extras == null) {
      _extrasKey = key;
      _extras = ProductExtrasRepository.instance.load(pid, variantId: vid);
    }
    return _extras!;
  }

  List<String> _images(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      final d = jsonDecode(raw);
      return d is List ? d.map((e) => '$e').where((e) => e.isNotEmpty).toList() : const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        final product = provider.product;

        if (product == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final productId = int.tryParse(product.pId ?? '') ?? 0;
        final variant = provider.hasVariants ? product.variants![provider.selectedIndex] : null;
        final variantId = int.tryParse(variant?.pvid ?? '') ?? 0;
        final categoryId = _deepestCategoryId(product);
        final selling = double.tryParse(provider.sellingPrice) ?? 0;
        final mrp = double.tryParse(provider.mrpPrice) ?? 0;
        final stock = int.tryParse(variant?.pvQuantity ?? product.pQty ?? '0') ?? 0;
        var images = _images(provider.images);
        final mainImage = variant?.pvMainImage ?? product.pMainImage ?? '';
        if (mainImage.isNotEmpty && !images.contains(mainImage)) images = [mainImage, ...images];

        Widget adSlot(String position) => SponsoredSlot(
              page: 'product',
              position: position,
              categoryId: categoryId,
              excludeProductId: productId,
              limit: 6,
            );

        void openReviews() => context.push(
              '/dynamicRoute',
              extra: () => ProductReviewsScreen(productId: productId, productName: product.pName),
            );

        return FutureBuilder<ProductExtras?>(
          future: _extrasFor(productId, variantId),
          builder: (context, snap) {
            final extras = snap.data;
            final address = context.watch<AddressProvider>().defaultAddress;
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Images + name + price ─────────────────────────────
                  Container(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            ProductCarousel(
                              imageMaps: images.map((e) => ProductImage.fromString(e)).toList(),
                              height: 330,
                            ),
                            Positioned(
                              top: 10,
                              right: 12,
                              child: ProductImageActions(
                                productId: productId,
                                productName: product.pName ?? 'Xotic product',
                                shareUrl: extras?.shareUrl ?? '',
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.pName ?? '',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF111827),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ProductPriceBlock(
                                sellingPrice: selling,
                                mrp: mrp,
                                rating: extras?.rating ?? 0,
                                ratingCount: extras?.ratingCount ?? 0,
                                onRatingTap: openReviews,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (provider.hasVariants) ProductVariantComponent(variants: product.variants!),

                  if (extras != null) ProductOffersStrip(offers: extras.offers),

                  if (extras != null)
                    ProductDeliveryBlock(
                      delivery: extras.delivery,
                      inStock: stock > 0,
                      addressName: address?.caName,
                      addressCity: address?.caCity,
                      addressPincode: address?.caPincode,
                    ),

                  ProductConfidenceGrid(
                    freeDelivery: extras?.delivery.free ?? product.pFreeShipping == "1",
                    returnable: extras?.returnable ?? product.pReturn == "1",
                    replaceable: extras?.replaceable ?? product.pReplace == "1",
                    cod: extras?.cod ?? product.pCashOnDelivery == "1",
                    warranty: extras?.warranty,
                  ),

                  if (extras != null)
                    ProductSectionsBlock(
                      sections: extras.sections,
                      description: (product.pShortDesc ?? '').trim().isNotEmpty ? product.pShortDesc : product.pDesc,
                    )
                  else if (snap.connectionState == ConnectionState.done)
                    ProductDetailsComponent(product: product),

                  ProductReviewsEntry(
                    rating: extras?.rating ?? 0,
                    count: extras?.ratingCount ?? 0,
                    onTap: openReviews,
                  ),

                  adSlot('top'),

                  Consumer<InteractionProvider>(
                    builder: (context, interactionProvider, _) {
                      final recentItems = interactionProvider.productInteractions.reversed
                          .where((e) => e.product.pId != product.pId)
                          .map(
                            (entry) => <String, dynamic>{
                              'p_id': entry.product.pId,
                              'productName': entry.product.pName ?? '',
                              'imgages': entry.product.pMainImage ?? '',
                              'discountedPrice': double.tryParse(entry.product.pSellingPrice ?? '0') ?? 0.0,
                              'initialPrice': double.tryParse(entry.product.pMrpPrice ?? '0') ?? 0.0,
                              'discount': int.tryParse(entry.product.pDiscount ?? '0') ?? 0,
                              'isFreeDelivery': entry.product.pFreeShipping == '1',
                              'ratings': 0,
                              'pId': entry.product.pId,
                            },
                          )
                          .toList();

                      if (recentItems.isEmpty) return const SizedBox.shrink();

                      return Container(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 6),
                        child: HomePageItemShowingSection(
                          title: 'Recently Viewed',
                          itemList: recentItems,
                          frontItemLength: recentItems.length.clamp(1, 10),
                          rows: 1,
                          redirectTo: () => context.push(
                            '/productGrid',
                            extra: {"title": "Recently Viewed", "items": recentItems},
                          ),
                        ),
                      );
                    },
                  ),

                  adSlot('bottom'),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Most specific category the product is listed in (ads match any level).
int? _deepestCategoryId(ProductModel p) {
  final ids = [
    p.pSevenCId, p.pSixCId, p.pFiveCId, p.pFourCId, p.pThirdCId, p.pSecondCId, p.pFirstCId,
  ];
  for (final id in ids) {
    final v = int.tryParse(id ?? '') ?? 0;
    if (v > 0) return v;
  }
  return null;
}
