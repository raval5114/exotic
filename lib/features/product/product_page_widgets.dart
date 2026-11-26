import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/blocs/wishList/bloc/wishlist_bloc.dart';
import 'package:exotic/data/blocs/wishList/bloc/wishlist_event.dart';
import 'package:exotic/data/blocs/wishList/bloc/wishlist_state.dart';
import 'package:exotic/data/providers/user_provider.dart';
import 'package:exotic/data/providers/wishlist_provider.dart';
import 'package:exotic/features/help/content_screens.dart';
import 'package:exotic/features/product/product_extras.dart';
import 'package:exotic/utils/auth_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

// Compact, Amazon / Flipkart-like product page blocks. Each block is a white card
// separated from the next by a thin grey gap (no large empty spaces).

const _kGreen = Color(0xFF16A34A);
const _kLink = Color(0xFF7C3AED);

/// White card used by every block on the product page.
class PBlock extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const PBlock({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 12)});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 6),
        padding: padding,
        child: child,
      );
}

/// Block title ("Offers", "Product details" …).
class PTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const PTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: XColors.text),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

// ─── Wishlist + share buttons on the product image ──────────────────────────

class ProductImageActions extends StatelessWidget {
  final int productId;
  final String productName;
  final String shareUrl;
  const ProductImageActions({
    super.key,
    required this.productId,
    required this.productName,
    required this.shareUrl,
  });

  void _toggleWishlist(BuildContext context, bool isWishlisted) {
    final user = context.read<UserProvider>().user;
    if (user == null || user.customerId == 0) {
      showLoginDialog(context);
      return;
    }
    HapticFeedback.selectionClick();
    final wp = context.read<WishlistProvider>();
    if (isWishlisted) {
      final matches = wp.wishlist.where((e) => e.productId == productId);
      if (matches.isEmpty) return;
      context.read<WishlistBloc>().add(RemoveWishlistEvent(wishlistid: matches.first.wishlistId));
      wp.removeByProduct(productId);
    } else {
      context.read<WishlistBloc>().add(AddWishlistEvent(cid: user.customerId, pid: productId));
    }
  }

  Future<void> _share(BuildContext context) async {
    HapticFeedback.selectionClick();
    final url = shareUrl.isNotEmpty ? shareUrl : 'https://xotic.in/detail/$productId';
    await SharePlus.instance.share(ShareParams(text: '$productName\n$url', subject: productName));
  }

  @override
  Widget build(BuildContext context) {
    final isWishlisted = context.watch<WishlistProvider>().isWishlisted(productId);
    final busy = context.watch<WishlistBloc>().state is WishlistLoadingState;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundAction(
          tooltip: isWishlisted ? 'Remove from wishlist' : 'Add to wishlist',
          onTap: busy ? null : () => _toggleWishlist(context, isWishlisted),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(
              isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(isWishlisted),
              color: isWishlisted ? XColors.pink : Colors.black54,
              size: 21,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _RoundAction(
          tooltip: 'Share',
          onTap: () => _share(context),
          child: const Icon(Icons.share_outlined, color: Colors.black54, size: 20),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String tooltip;
  const _RoundAction({required this.child, required this.onTap, required this.tooltip});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 2,
          shadowColor: Colors.black26,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 40, height: 40, child: Center(child: child)),
          ),
        ),
      );
}

// ─── Price block ─────────────────────────────────────────────────────────────

class ProductPriceBlock extends StatelessWidget {
  final double sellingPrice;
  final double mrp;
  final double rating;
  final int ratingCount;
  final VoidCallback? onRatingTap;
  const ProductPriceBlock({
    super.key,
    required this.sellingPrice,
    required this.mrp,
    this.rating = 0,
    this.ratingCount = 0,
    this.onRatingTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasOff = mrp > 0 && sellingPrice > 0 && mrp > sellingPrice;
    final pct = hasOff ? ((mrp - sellingPrice) / mrp * 100).round() : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ratingCount > 0) ...[
          InkWell(
            onTap: onRatingTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: _kGreen, borderRadius: BorderRadius.circular(4)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(rating.toStringAsFixed(1),
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 2),
                    const Icon(Icons.star_rounded, color: Colors.white, size: 13),
                  ]),
                ),
                const SizedBox(width: 6),
                Text('$ratingCount rating${ratingCount == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 12.5, color: XColors.muted)),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 8,
          runSpacing: 2,
          children: [
            if (hasOff && pct > 0)
              Text('↓$pct%',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _kGreen, height: 1.1)),
            if (hasOff)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(formatRupee(mrp),
                    style: const TextStyle(
                      fontSize: 15,
                      color: XColors.faint,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: XColors.faint,
                    )),
              ),
            Text(formatRupee(sellingPrice),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: XColors.text, height: 1.1)),
          ],
        ),
        if (hasOff) ...[
          const SizedBox(height: 4),
          Text('You save ${formatRupee(mrp - sellingPrice)} · Inclusive of all taxes',
              style: const TextStyle(fontSize: 12, color: XColors.muted)),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Inclusive of all taxes', style: TextStyle(fontSize: 12, color: XColors.muted)),
          ),
      ],
    );
  }
}

// ─── Offers (horizontal cards like Amazon) ───────────────────────────────────

class ProductOffersStrip extends StatelessWidget {
  final List<ProductOffer> offers;
  const ProductOffersStrip({super.key, required this.offers});

  void _showAll(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        maxChildSize: .9,
        builder: (ctx, sc) => ListView(
          controller: sc,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(color: XColors.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const Text('All offers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...offers.map((o) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: XColors.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.local_offer_rounded, color: _kGreen, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            const SizedBox(height: 3),
                            Text(o.subtitle, style: const TextStyle(fontSize: 12.5, color: XColors.muted)),
                            if (o.validTill != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text('Valid till ${o.validTill}',
                                    style: const TextStyle(fontSize: 11.5, color: XColors.faint)),
                              ),
                          ],
                        ),
                      ),
                      _CodeChip(code: o.code),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) return const SizedBox.shrink();
    return PBlock(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: PTitle('Offers'),
          ),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: offers.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final o = offers[i];
                final headline = o.priceAfter != null && o.saveAmount > 0
                    ? 'Buy for ${formatRupee(o.priceAfter!)}'
                    : o.title;
                return Container(
                  width: 230,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: XColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(text: headline,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: XColors.text)),
                          if (o.saveAmount > 0 && o.priceAfter != null) ...[
                            const TextSpan(text: '  '),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                color: const Color(0xFFCFF5D2),
                                child: Text('-${formatRupee(o.saveAmount)}',
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ],
                        ]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        const Icon(Icons.local_offer_outlined, size: 16, color: _kGreen),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('Code ${o.code}',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: XColors.textBody)),
                        ),
                      ]),
                      const SizedBox(height: 3),
                      Text(o.subtitle.split(' · ').first,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: _kGreen)),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: InkWell(
              onTap: () => _showAll(context),
              child: Text('See all offers ›',
                  style: const TextStyle(color: _kLink, fontWeight: FontWeight.w600, fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeChip extends StatelessWidget {
  final String code;
  const _CodeChip({required this.code});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () {
          Clipboard.setData(ClipboardData(text: code));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Code $code copied'), behavior: SnackBarBehavior.floating),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(color: _kLink.withOpacity(.5), style: BorderStyle.solid),
            borderRadius: BorderRadius.circular(6),
            color: XColors.primarySoft,
          ),
          child: Text(code,
              style: const TextStyle(color: _kLink, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: .5)),
        ),
      );
}

// ─── Delivery block (Amazon style) ───────────────────────────────────────────

class ProductDeliveryBlock extends StatelessWidget {
  final DeliveryInfo delivery;
  final bool inStock;
  final String? addressName;
  final String? addressCity;
  final String? addressPincode;
  const ProductDeliveryBlock({
    super.key,
    required this.delivery,
    required this.inStock,
    this.addressName,
    this.addressCity,
    this.addressPincode,
  });

  @override
  Widget build(BuildContext context) {
    final name = (addressName ?? delivery.name ?? '').trim();
    final city = (addressCity ?? delivery.city ?? '').trim();
    final pin = (addressPincode ?? delivery.pincode ?? '').trim();
    return PBlock(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (delivery.unserviceable)
            const Text('Not deliverable to this pincode',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: XColors.danger))
          else
            Text.rich(TextSpan(
              style: const TextStyle(fontSize: 15, color: XColors.text, height: 1.4),
              children: [
                TextSpan(
                  text: delivery.free ? 'FREE delivery' : '${delivery.label} ',
                  style: TextStyle(color: delivery.free ? _kGreen : XColors.text, fontWeight: FontWeight.w600),
                ),
                if (delivery.dateText != null) ...[
                  const TextSpan(text: ' '),
                  TextSpan(text: delivery.dateText, style: const TextStyle(fontWeight: FontWeight.w800)),
                ],
                const TextSpan(text: '.'),
              ],
            )),
          if (!delivery.unserviceable && delivery.expressCharge != null && delivery.expressDateText != null) ...[
            const SizedBox(height: 4),
            Text.rich(TextSpan(
              style: const TextStyle(fontSize: 13.5, color: XColors.textBody, height: 1.4),
              children: [
                const TextSpan(text: 'Or fastest delivery '),
                TextSpan(text: delivery.expressDateText, style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: ' for ${formatRupee(delivery.expressCharge!)}'),
              ],
            )),
          ],
          const SizedBox(height: 10),
          InkWell(
            onTap: () => context.push('/viewAddress'),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 18, color: XColors.textBody),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    pin.isEmpty ? 'Add a delivery address to see the delivery date' : 'Deliver to $name - $city $pin',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _kLink, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: XColors.faint, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(inStock ? 'In stock' : 'Currently out of stock',
              style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w600, color: inStock ? _kGreen : XColors.danger)),
        ],
      ),
    );
  }
}

// ─── "Shop with confidence" grid ─────────────────────────────────────────────

class ProductConfidenceGrid extends StatelessWidget {
  final bool freeDelivery;
  final bool returnable;
  final bool replaceable;
  final bool cod;
  final String? warranty;
  const ProductConfidenceGrid({
    super.key,
    required this.freeDelivery,
    required this.returnable,
    required this.replaceable,
    required this.cod,
    this.warranty,
  });

  @override
  Widget build(BuildContext context) {
    void openReturns() => context.push('/dynamicRoute', extra: () => const PolicyScreen(page: 'returns'));
    final items = <(IconData, String, VoidCallback?)>[
      (Icons.local_shipping_outlined, freeDelivery ? 'Free Delivery' : 'Fast Delivery', null),
      if (returnable)
        (Icons.assignment_return_outlined, '7 days Returnable', openReturns)
      else if (replaceable)
        (Icons.autorenew_rounded, '7 days Replacement', openReturns)
      else
        (Icons.block_rounded, 'Not Returnable', openReturns),
      (Icons.verified_user_outlined, warranty ?? 'Warranty Policy', openReturns),
      (Icons.lock_outline_rounded, 'Secure transaction',
          () => context.push('/dynamicRoute', extra: () => const PolicyScreen(page: 'privacy'))),
      if (cod) (Icons.payments_outlined, 'Cash on Delivery', null),
    ];
    return PBlock(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PTitle('Shop with confidence'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 4.6,
            mainAxisSpacing: 4,
            crossAxisSpacing: 8,
            children: items
                .map((it) => InkWell(
                      onTap: it.$3,
                      child: Row(
                        children: [
                          Icon(it.$1, size: 22, color: XColors.textBody),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(it.$2,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: it.$3 != null ? _kLink : XColors.textBody,
                                  fontWeight: FontWeight.w500,
                                )),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ─── Product details grouped by section (same sections as the website) ──────

class ProductSectionsBlock extends StatefulWidget {
  final List<DetailSection> sections;
  final String? description;
  const ProductSectionsBlock({super.key, required this.sections, this.description});

  @override
  State<ProductSectionsBlock> createState() => _ProductSectionsBlockState();
}

class _ProductSectionsBlockState extends State<ProductSectionsBlock> {
  final Set<int> _open = {0, 1};
  bool _descOpen = false;

  @override
  Widget build(BuildContext context) {
    final desc = (widget.description ?? '').replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (widget.sections.isEmpty && desc.isEmpty) return const SizedBox.shrink();
    return PBlock(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PTitle('Product details',
              trailing: widget.sections.length > 1
                  ? InkWell(
                      onTap: () => setState(() {
                        if (_open.length == widget.sections.length) {
                          _open.clear();
                        } else {
                          _open.addAll(List.generate(widget.sections.length, (i) => i));
                        }
                      }),
                      child: Text(_open.length == widget.sections.length ? 'Collapse all' : 'Expand all',
                          style: const TextStyle(color: _kLink, fontWeight: FontWeight.w600, fontSize: 13)),
                    )
                  : null),
          if (desc.isNotEmpty) ...[
            Text(desc,
                maxLines: _descOpen ? null : 3,
                overflow: _descOpen ? TextOverflow.visible : TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, color: XColors.textBody, height: 1.45)),
            if (desc.length > 160)
              InkWell(
                onTap: () => setState(() => _descOpen = !_descOpen),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(_descOpen ? 'Show less' : 'Read more',
                      style: const TextStyle(color: _kLink, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ),
            const SizedBox(height: 8),
          ],
          ...List.generate(widget.sections.length, (i) {
            final s = widget.sections[i];
            final open = _open.contains(i);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFEEE7FB)),
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => open ? _open.remove(i) : _open.add(i)),
                    child: Container(
                      color: const Color(0xFFFAF7FF),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Container(width: 3, height: 16, color: XColors.secondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(s.title,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: XColors.text)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1E8FF), borderRadius: BorderRadius.circular(20)),
                            child: Text('${s.rows.length}',
                                style: const TextStyle(fontSize: 11.5, color: XColors.primary, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 6),
                          AnimatedRotation(
                            turns: open ? .5 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: const Icon(Icons.keyboard_arrow_down_rounded, color: XColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (open)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                      child: Column(
                        children: List.generate(s.rows.length, (r) {
                          final row = s.rows[r];
                          return Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              border: r == s.rows.length - 1
                                  ? null
                                  : const Border(bottom: BorderSide(color: Color(0xFFF3F0F9))),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Text(row.key,
                                      style: const TextStyle(fontSize: 13, color: XColors.muted)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 5,
                                  child: Text(row.value,
                                      style: const TextStyle(
                                          fontSize: 13, color: XColors.text, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Ratings entry row (opens the full reviews screen) ───────────────────────

class ProductReviewsEntry extends StatelessWidget {
  final double rating;
  final int count;
  final VoidCallback onTap;
  const ProductReviewsEntry({super.key, required this.rating, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        child: InkWell(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ratings & Reviews',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: XColors.text)),
                      const SizedBox(height: 4),
                      if (count > 0)
                        Row(children: [
                          ...List.generate(5, (i) => Icon(
                                i < rating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                                size: 17, color: const Color(0xFFF5A623))),
                          const SizedBox(width: 6),
                          Text('${rating.toStringAsFixed(1)} · $count review${count == 1 ? '' : 's'}',
                              style: const TextStyle(fontSize: 13, color: XColors.muted)),
                        ])
                      else
                        const Text('No reviews yet — be the first to review',
                            style: TextStyle(fontSize: 13, color: XColors.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: XColors.faint),
              ],
            ),
          ),
        ),
      );
}
