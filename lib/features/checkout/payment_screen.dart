import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/features/checkout/checkout_controller.dart';
import 'package:exotic/core/nav.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:exotic/features/checkout/offers_widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Step 3 · Payment — choose Online (Cashfree) or Cash on Delivery.
class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  Future<void> _pay(BuildContext context, CheckoutController c, {bool retry = false}) async {
    final outcome = retry ? await c.retryPayment() : await c.placeOrder();
    if (!context.mounted) return;

    switch (outcome.type) {
      case OrderOutcomeType.placed:
      case OrderOutcomeType.paid:
      case OrderOutcomeType.pending:
        context.go('/order-result', extra: outcome);
        break;
      case OrderOutcomeType.failed:
        _showFailed(context, c, outcome);
        break;
      case OrderOutcomeType.priceChanged:
        await showDialog<void>(
          context: context,
          builder: (d) => AlertDialog(
            title: const Text('Price updated'),
            content: Text(
              '${outcome.message}\n\nNew total: ${inr(c.payable)}',
              style: const TextStyle(height: 1.4),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: const Text('OK')),
            ],
          ),
        );
        break;
      case OrderOutcomeType.blocked:
      case OrderOutcomeType.error:
        xToast(context, outcome.message, error: true);
        break;
    }
  }

  void _showFailed(BuildContext context, CheckoutController c, OrderOutcome o) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(XSpace.xl, XSpace.xl, XSpace.xl, XSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: XColors.dangerSoft, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: XColors.danger, size: 34),
              ),
              const SizedBox(height: XSpace.lg),
              const Text('Payment not completed',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: XColors.text)),
              const SizedBox(height: XSpace.sm),
              Text(o.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: XColors.muted, height: 1.4)),
              const SizedBox(height: XSpace.xl),
              SizedBox(
                width: double.infinity,
                child: XPrimaryButton(
                  label: 'Retry payment of ${inr(o.amount)}',
                  onPressed: () {
                    Navigator.pop(sheet);
                    _pay(context, c, retry: true);
                  },
                ),
              ),
              if (c.codAvailable) ...[
                const SizedBox(height: XSpace.sm),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheet);
                      c.selectMethod(PayMethod.cod);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: XColors.primary,
                      side: const BorderSide(color: XColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Pay with Cash on Delivery', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CheckoutController>();
    final s = c.summary!;
    final isCod = c.method == PayMethod.cod;

    return PopScope(
      canPop: !c.busy,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: XColors.bg,
            appBar: xAppBar(context, title: 'Payment', subtitle: 'Step 3 of 3'),
            body: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                const XCheckoutSteps(current: 2),
                const SizedBox(height: XSpace.sm),
                Container(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: XSpace.sm),
                  padding: const EdgeInsets.symmetric(horizontal: XSpace.lg, vertical: 14),
                  child: Row(
                    children: [
                      const Text('Total Amount', style: TextStyle(fontSize: 14, color: XColors.textBody)),
                      const Spacer(),
                      Text(inr(c.payable),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: XColors.primary)),
                    ],
                  ),
                ),
                XSection(
                  title: 'Payment method',
                  padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.lg, XSpace.lg, XSpace.sm),
                  child: Column(
                    children: [
                      _MethodTile(
                        selected: !isCod,
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Pay Online',
                        subtitle: 'UPI, Cards, Net Banking, Wallets & EMI',
                        badges: const ['UPI', 'VISA', 'RuPay', 'Mastercard'],
                        onTap: () => c.selectMethod(PayMethod.online),
                      ),
                      const Divider(height: 1, color: XColors.divider),
                      _MethodTile(
                        selected: isCod,
                        enabled: s.cod.available,
                        icon: Icons.payments_outlined,
                        title: 'Cash on Delivery',
                        subtitle: s.cod.available
                            ? [
                                'Pay at your doorstep',
                                if (s.cod.delivery > s.online.delivery) '${inr(s.cod.delivery - s.online.delivery)} extra for COD',
                                if (s.cod.prepaidOfferLost > 0) 'no prepaid offer (${inr(s.cod.prepaidOfferLost)})',
                              ].join(' · ')
                            : (s.cod.reason ?? 'Not available for this order'),
                        onTap: () => c.selectMethod(PayMethod.cod),
                      ),
                    ],
                  ),
                ),
                XOffersSection(summary: s, cod: isCod, onOpenProduct: (id) => openProduct(context, id)),
                if (isCod && s.cod.prepaidOfferLost > 0)
                  Container(
                    margin: const EdgeInsets.fromLTRB(XSpace.lg, 0, XSpace.lg, XSpace.sm),
                    padding: const EdgeInsets.symmetric(horizontal: XSpace.md, vertical: 10),
                    decoration: BoxDecoration(color: XColors.warningSoft, borderRadius: BorderRadius.circular(10)),
                    child: Text('Pay online to save ${inr(s.cod.prepaidOfferLost)} more — prepaid offers do not apply to Cash on Delivery.',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFFB45309), height: 1.35)),
                  ),
                XSection(
                  title: 'Price Details',
                  child: XPriceDetails(
                    itemCount: s.totalQuantity,
                    totalMrp: s.price.totalMrp,
                    discount: s.price.discount,
                    discountRows: c.discountRows,
                    delivery: c.deliveryForMethod,
                    platformFee: s.price.platformFee,
                    total: c.payable,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: XSpace.xl, vertical: XSpace.lg),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 18, color: XColors.muted),
                      SizedBox(width: XSpace.sm),
                      Expanded(
                        child: Text(
                          'Payments are processed securely by Cashfree. Xotic never stores your card or UPI details.',
                          style: TextStyle(fontSize: 12, color: XColors.muted, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: XPriceActionBar(
              amount: c.payable,
              actionLabel: isCod ? 'Place Order' : 'Pay Now',
              loading: c.busy,
              onAction: () => _pay(context, c),
            ),
          ),
          if (c.busy) _BusyOverlay(label: c.busyLabel),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final bool selected;
  final bool enabled;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<String> badges;
  final VoidCallback onTap;

  const _MethodTile({
    required this.selected,
    this.enabled = true,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badges = const [],
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.only(top: 2), child: XRadio(selected: selected && enabled, enabled: enabled)),
              const SizedBox(width: XSpace.md),
              Icon(icon, color: selected ? XColors.primary : XColors.muted, size: 22),
              const SizedBox(width: XSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: XColors.text)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 12, color: enabled ? XColors.muted : XColors.danger, height: 1.35)),
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: badges
                            .map((b) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: XColors.border),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(b,
                                      style: const TextStyle(
                                          fontSize: 10, fontWeight: FontWeight.w700, color: XColors.muted)),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BusyOverlay extends StatelessWidget {
  final String label;
  const _BusyOverlay({required this.label});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.35),
        child: Center(
          child: Container(
            width: 260,
            padding: const EdgeInsets.symmetric(horizontal: XSpace.xl, vertical: XSpace.xxl),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(strokeWidth: 3, color: XColors.primary),
                ),
                const SizedBox(height: XSpace.lg),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600, color: XColors.text, decoration: TextDecoration.none)),
                const SizedBox(height: 6),
                const Text('Please don\'t close the app or press back',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: XColors.muted, decoration: TextDecoration.none)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
