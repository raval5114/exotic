import 'package:exotic/core/nav.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/features/checkout/address_picker_sheet.dart';
import 'package:exotic/features/checkout/checkout_controller.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:exotic/features/checkout/offers_widgets.dart';
import 'package:exotic/features/checkout/payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Step 2 · Order Summary (address + items + price details).
class CheckoutScreen extends StatelessWidget {
  final CheckoutRequest request;
  const CheckoutScreen({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CheckoutController(request: request)..load(),
      child: const _CheckoutView(),
    );
  }
}

class _CheckoutView extends StatefulWidget {
  const _CheckoutView();
  @override
  State<_CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<_CheckoutView> {
  final _priceKey = GlobalKey();

  void _scrollToPrice() {
    final ctx = _priceKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  Future<void> _changeAddress(CheckoutController c) async {
    final id = await showAddressPicker(context, selectedId: c.address?.id);
    if (id != null) await c.selectAddress(id);
  }

  Future<void> _continue(CheckoutController c) async {
    final s = c.summary!;
    if (s.address == null) {
      await _changeAddress(c);
      return;
    }
    if (!s.canPlaceOrder) {
      xToast(context, s.blockers.isNotEmpty ? s.blockers.first : 'Unable to continue', error: true);
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(value: c, child: const PaymentScreen()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CheckoutController>();
    final s = c.summary;

    return Scaffold(
      backgroundColor: XColors.bg,
      appBar: xAppBar(context, title: 'Order Summary'),
      body: switch (c.phase) {
        CheckoutPhase.loading => const _SummarySkeleton(),
        CheckoutPhase.error => XErrorView(message: c.errorMessage ?? 'Something went wrong', onRetry: c.load),
        CheckoutPhase.ready => Stack(
            children: [
              RefreshIndicator(
                color: XColors.primary,
                onRefresh: () => c.load(silent: true),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    const XCheckoutSteps(current: 1),
                    const SizedBox(height: XSpace.sm),
                    _AddressCard(address: s!.address, onChange: () => _changeAddress(c)),
                    if (s.blockers.isNotEmpty && s.address != null) _BlockersBanner(blockers: s.blockers, buyNow: c.request.isBuyNow),
                    _ItemsSection(controller: c),
                    XSection(title: 'Coupons & seller codes', child: XCouponBox(controller: c)),
                    XOffersSection(summary: s, onOpenProduct: (id) => openProduct(context, id)),
                    XSection(
                      key: _priceKey,
                      title: 'Price Details',
                      child: XPriceDetails(
                        itemCount: s.totalQuantity,
                        totalMrp: s.price.totalMrp,
                        discount: s.price.discount,
                        discountRows: s.price.discountRows(cod: false),
                        delivery: s.price.delivery,
                        platformFee: s.price.platformFee,
                        total: s.price.total,
                      ),
                    ),
                    if (s.price.offerDiscount > s.price.offerDiscountCod)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(XSpace.lg, 0, XSpace.lg, XSpace.sm),
                        child: Text('Includes a prepaid offer — it applies when you pay online.',
                            style: TextStyle(fontSize: 12, color: XColors.muted)),
                      ),
                    const _TrustStrip(),
                  ],
                ),
              ),
              if (c.refreshing)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 2, color: XColors.primary, backgroundColor: Colors.transparent),
                ),
            ],
          ),
      },
      bottomNavigationBar: c.phase == CheckoutPhase.ready && s != null
          ? XPriceActionBar(
              amount: s.price.total,
              strikeAmount: s.price.totalMrp,
              actionLabel: s.address == null ? 'Add Address' : 'Continue',
              onAction: c.refreshing || (s.address != null && !s.canPlaceOrder) ? null : () => _continue(c),
              onTapDetails: _scrollToPrice,
            )
          : null,
    );
  }
}

class _AddressCard extends StatelessWidget {
  final CheckoutAddress? address;
  final VoidCallback onChange;
  const _AddressCard({required this.address, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final a = address;
    return XSection(
      child: a == null
          ? InkWell(
              onTap: onChange,
              child: const Row(
                children: [
                  Icon(Icons.add_location_alt_outlined, color: XColors.primary),
                  SizedBox(width: XSpace.md),
                  Expanded(
                    child: Text(
                      'Add a delivery address to continue',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: XColors.text),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: XColors.muted),
                ],
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('Deliver to: ', style: TextStyle(fontSize: 13, color: XColors.muted)),
                          Flexible(
                            child: Text(
                              '${a.name}, ${a.pincode}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: XColors.text),
                            ),
                          ),
                          const SizedBox(width: XSpace.sm),
                          XTag(a.badge.toUpperCase(), color: XColors.muted, bg: XColors.divider),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.full,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: XColors.textBody, height: 1.35),
                      ),
                      if (a.phone.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(a.phone, style: const TextStyle(fontSize: 13, color: XColors.textBody)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: XSpace.sm),
                OutlinedButton(
                  onPressed: onChange,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: XColors.primary,
                    side: const BorderSide(color: XColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    minimumSize: const Size(0, 34),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Change', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ],
            ),
    );
  }
}

class _BlockersBanner extends StatelessWidget {
  final List<String> blockers;
  final bool buyNow;
  const _BlockersBanner({required this.blockers, required this.buyNow});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: XSpace.sm),
      padding: const EdgeInsets.all(XSpace.md),
      color: XColors.dangerSoft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: XColors.danger, size: 20),
          const SizedBox(width: XSpace.sm),
          Expanded(
            child: Text(
              buyNow
                  ? 'This item can\'t be ordered right now. Please check the details below.'
                  : 'Some items can\'t be ordered right now. Remove them from your cart to continue.',
              style: const TextStyle(color: XColors.danger, fontSize: 13, fontWeight: FontWeight.w500, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemsSection extends StatelessWidget {
  final CheckoutController controller;
  const _ItemsSection({required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = controller.summary!;
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: XSpace.sm),
      child: Column(
        children: [
          if (s.deliveryBy != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.md, XSpace.lg, 0),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_outlined, size: 18, color: XColors.success),
                  const SizedBox(width: XSpace.sm),
                  Text(
                    'Delivery by ${s.deliveryBy}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: XColors.text),
                  ),
                ],
              ),
            ),
          for (var i = 0; i < s.items.length; i++) ...[
            _ItemTile(
              item: s.items[i],
              buyNow: controller.request.isBuyNow,
              onQty: controller.changeQuantity,
            ),
            if (i < s.items.length - 1) const Divider(height: 1, color: XColors.divider, indent: 16, endIndent: 16),
          ],
          if (!controller.request.isBuyNow)
            InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: XColors.divider))),
                alignment: Alignment.center,
                child: const Text(
                  'Edit cart',
                  style: TextStyle(color: XColors.primary, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final CheckoutItem item;
  final bool buyNow;
  final ValueChanged<int> onQty;
  const _ItemTile({required this.item, required this.buyNow, required this.onQty});

  @override
  Widget build(BuildContext context) {
    final it = item;
    final dim = !it.ok;
    return Opacity(
      opacity: dim ? 0.6 : 1,
      child: Padding(
        padding: const EdgeInsets.all(XSpace.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                InkWell(
                  onTap: () => openProduct(context, it.productId),
                  child: XThumb(url: it.image, size: 76),
                ),
                const SizedBox(height: XSpace.sm),
                if (buyNow && it.available)
                  _QtyStepper(qty: it.quantity, onChanged: onQty)
                else
                  Text('Qty: ${it.quantity}', style: const TextStyle(fontSize: 12, color: XColors.muted)),
              ],
            ),
            const SizedBox(width: XSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    it.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: XColors.text, height: 1.3),
                  ),
                  if (it.variantName != null) ...[
                    const SizedBox(height: 2),
                    Text(it.variantName!, style: const TextStyle(fontSize: 12, color: XColors.muted)),
                  ],
                  if (it.sellerName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('Seller: ${it.sellerName}', style: const TextStyle(fontSize: 12, color: XColors.muted)),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      if (it.discountPercent > 0)
                        Text('${it.discountPercent}% off',
                            style: const TextStyle(color: XColors.success, fontWeight: FontWeight.w700, fontSize: 13)),
                      if (it.mrp > it.price)
                        Text(inr(it.lineMrp),
                            style: const TextStyle(
                                color: XColors.faint, decoration: TextDecoration.lineThrough, fontSize: 13)),
                      Text(inr(it.lineTotal),
                          style: const TextStyle(color: XColors.text, fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (!it.available)
                    _warn(it.unavailableReason ?? 'Unavailable')
                  else if (!it.deliverable)
                    _warn('Not deliverable to this pincode')
                  else
                    Text(
                      it.deliveryCharge <= 0 ? 'FREE Delivery' : 'Delivery ${inr(it.deliveryCharge)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: it.deliveryCharge <= 0 ? XColors.success : XColors.textBody,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _warn(String t) => Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 14, color: XColors.danger),
          const SizedBox(width: 4),
          Flexible(
            child: Text(t, style: const TextStyle(fontSize: 12, color: XColors.danger, fontWeight: FontWeight.w600)),
          ),
        ],
      );
}

class _QtyStepper extends StatelessWidget {
  final int qty;
  final ValueChanged<int> onChanged;
  const _QtyStepper({required this.qty, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, VoidCallback? f) => InkWell(
          onTap: f,
          child: SizedBox(
            width: 26,
            height: 26,
            child: Icon(i, size: 16, color: f == null ? XColors.border : XColors.text),
          ),
        );
    return Container(
      decoration: BoxDecoration(border: Border.all(color: XColors.border), borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, qty > 1 ? () => onChanged(qty - 1) : null),
          SizedBox(
            width: 22,
            child: Text('$qty', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          btn(Icons.add_rounded, qty < 10 ? () => onChanged(qty + 1) : null),
        ],
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: XSpace.xl, vertical: XSpace.lg),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, color: XColors.muted, size: 26),
          SizedBox(width: XSpace.md),
          Expanded(
            child: Text(
              'Safe and secure payments. Easy returns. 100% authentic products.',
              style: TextStyle(fontSize: 12, color: XColors.muted, fontWeight: FontWeight.w500, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(XSpace.lg),
      children: const [
        XSkeleton(height: 54, radius: 10),
        SizedBox(height: XSpace.md),
        XSkeleton(height: 88, radius: 10),
        SizedBox(height: XSpace.md),
        XSkeleton(height: 120, radius: 10),
        SizedBox(height: XSpace.md),
        XSkeleton(height: 120, radius: 10),
        SizedBox(height: XSpace.md),
        XSkeleton(height: 170, radius: 10),
      ],
    );
  }
}
