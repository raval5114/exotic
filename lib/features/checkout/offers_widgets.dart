import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/features/checkout/checkout_controller.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:flutter/material.dart';

/// Coupon box: Xotic coupons and sellers' own codes (coupon / gift card).
class XCouponBox extends StatefulWidget {
  final CheckoutController controller;
  const XCouponBox({super.key, required this.controller});

  @override
  State<XCouponBox> createState() => _XCouponBoxState();
}

class _XCouponBoxState extends State<XCouponBox> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    FocusScope.of(context).unfocus();
    final ok = await widget.controller.applyCoupon(_text.text);
    if (ok && mounted) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final applied = c.couponCode;
    final msg = c.couponMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (applied != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: XSpace.md, vertical: 10),
            decoration: BoxDecoration(
              color: XColors.successSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_offer_rounded, color: XColors.success, size: 18),
                const SizedBox(width: XSpace.sm),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: applied, style: const TextStyle(fontWeight: FontWeight.w800, color: XColors.text)),
                    const TextSpan(text: ' applied', style: TextStyle(color: XColors.textBody)),
                  ])),
                ),
                TextButton(
                  onPressed: c.refreshing ? null : c.removeCoupon,
                  style: TextButton.styleFrom(foregroundColor: XColors.danger, minimumSize: const Size(0, 32)),
                  child: const Text('Remove', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: TextField(
                    controller: _text,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _apply(),
                    decoration: InputDecoration(
                      hintText: 'Enter coupon or seller code',
                      hintStyle: const TextStyle(fontSize: 13, color: XColors.faint),
                      contentPadding: const EdgeInsets.symmetric(horizontal: XSpace.md),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: XColors.border)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: XColors.border)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: XColors.primary, width: 1.4)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: XSpace.sm),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: c.applyingCoupon ? null : _apply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: XColors.primarySoft,
                    foregroundColor: XColors.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: c.applyingCoupon
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: XColors.primary))
                      : const Text('Apply', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        if (msg != null && msg.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(msg, style: TextStyle(fontSize: 12, height: 1.35, color: c.couponError ? XColors.danger : XColors.success)),
        ],
      ],
    );
  }
}

/// "Offers on your order": applied seller offers with savings, then offers that can still be unlocked.
/// [cod] switches the savings to Cash on Delivery (prepaid offers do not apply there).
class XOffersSection extends StatelessWidget {
  final CheckoutSummary summary;
  final bool cod;
  final void Function(int productId)? onOpenProduct;
  const XOffersSection({super.key, required this.summary, this.cod = false, this.onOpenProduct});

  @override
  Widget build(BuildContext context) {
    final applied = summary.offersApplied;
    final more = summary.offersAvailable;
    if (applied.isEmpty && more.isEmpty) return const SizedBox.shrink();
    final total = cod ? summary.price.offerDiscountCod : summary.price.offerDiscount;
    return XSection(
      title: 'Offers on your order',
      trailing: total > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: XColors.success, borderRadius: BorderRadius.circular(99)),
              child: Text('Saving ${inr(total)}',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final o in applied) _OfferTile(offer: o, cod: cod, onOpenProduct: onOpenProduct),
          for (final o in more) _OfferTile(offer: o, cod: cod, onOpenProduct: onOpenProduct),
          if (more.any((o) => o.state == 'locked'))
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text('To unlock an offer, add the products to your cart and check out again.',
                  style: TextStyle(fontSize: 11.5, color: XColors.muted)),
            ),
        ],
      ),
    );
  }
}

class _OfferTile extends StatelessWidget {
  final OfferCard offer;
  final bool cod;
  final void Function(int productId)? onOpenProduct;
  const _OfferTile({required this.offer, required this.cod, this.onOpenProduct});

  IconData get _icon => switch (offer.type) {
        'prepaid' => Icons.account_balance_wallet_outlined,
        'coupon' => Icons.confirmation_number_outlined,
        'buy_more' => Icons.layers_outlined,
        'fixed' => Icons.currency_rupee_rounded,
        'bundle' => Icons.inventory_2_outlined,
        'gift_card' => Icons.card_giftcard_rounded,
        _ => Icons.percent_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final saving = cod ? offer.savingCod : offer.saving;
    final isApplied = offer.applied;
    final active = isApplied && saving > 0;                 // gives a saving with the chosen payment method
    final lostWithCod = isApplied && cod && offer.saving > 0 && offer.savingCod <= 0;
    final codOnly = isApplied && !cod && offer.saving <= 0 && offer.savingCod > 0;

    late final Color border;
    late final Color bg;
    if (active) {
      border = const Color(0xFFBBF7D0);
      bg = const Color(0xFFF7FEF9);
    } else if (lostWithCod) {
      border = const Color(0xFFFDE68A);
      bg = const Color(0xFFFFFBEB);
    } else if (offer.state == 'locked') {
      border = const Color(0xFFC4B5FD);
      bg = Colors.white;
    } else {
      border = XColors.border;
      bg = const Color(0xFFFAFAFA);
    }

    final String badge;
    final Color badgeFg;
    final Color badgeBg;
    if (active) {
      badge = 'Applied';
      badgeFg = XColors.success;
      badgeBg = XColors.successSoft;
    } else if (lostWithCod) {
      badge = 'Online only';
      badgeFg = const Color(0xFFB45309);
      badgeBg = const Color(0xFFFEF3C7);
    } else if (codOnly) {
      badge = 'With COD';
      badgeFg = XColors.muted;
      badgeBg = XColors.divider;
    } else if (offer.state == 'better') {
      badge = 'Better offer used';
      badgeFg = XColors.muted;
      badgeBg = XColors.divider;
    } else {
      badge = 'Unlock';
      badgeFg = XColors.primary;
      badgeBg = XColors.primarySoft;
    }

    final String note;
    final Color noteColor;
    if (active) {
      note = 'You save ${inr(saving)}';
      noteColor = XColors.success;
    } else if (lostWithCod) {
      note = 'Not available with Cash on Delivery — pay online to save ${inr(offer.saving)}';
      noteColor = const Color(0xFFB45309);
    } else if (codOnly) {
      note = 'Applies if you choose Cash on Delivery (saves ${inr(offer.savingCod)}) — paying online gets you a better offer';
      noteColor = XColors.muted;
    } else {
      note = offer.hint;
      noteColor = offer.state == 'locked' ? const Color(0xFF5B21B6) : XColors.muted;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: XSpace.md),
      padding: const EdgeInsets.all(XSpace.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: active ? XColors.successSoft : XColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_icon, size: 19, color: active ? XColors.success : XColors.primary),
              ),
              const SizedBox(width: XSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(offer.title,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: XColors.text)),
                    const SizedBox(height: 2),
                    Text(
                      offer.seller.isNotEmpty ? '${offer.benefit} · by ${offer.seller}' : offer.benefit,
                      style: const TextStyle(fontSize: 12, color: XColors.muted, height: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: XSpace.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(99)),
                child: Text(badge, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: badgeFg)),
              ),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: XSpace.sm),
            Text(note, style: TextStyle(fontSize: 12.5, color: noteColor, fontWeight: active ? FontWeight.w700 : FontWeight.w500, height: 1.35)),
          ],
          if (offer.products.isNotEmpty) ...[
            const SizedBox(height: XSpace.sm),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: offer.products.length,
                separatorBuilder: (_, __) => const SizedBox(width: XSpace.sm),
                itemBuilder: (_, i) {
                  final p = offer.products[i];
                  final canOpen = !p.inCart && onOpenProduct != null;
                  return InkWell(
                    onTap: canOpen ? () => onOpenProduct!(p.id) : null,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 190),
                      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.applied ? const Color(0xFF86EFAC) : (canOpen ? const Color(0xFFC4B5FD) : XColors.border)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          XThumb(url: p.image, size: 30),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: canOpen ? XColors.primary : XColors.textBody)),
                          ),
                          if (canOpen) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.add_circle_outline_rounded, size: 15, color: XColors.primary),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
