import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/providers/cart_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Cart price details. Delivery charges depend on the address, so they are
/// calculated on the next (checkout) step — never guessed here.
class CartPriceingComponent extends StatelessWidget {
  const CartPriceingComponent({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    return XSection(
      title: 'Price Details',
      margin: const EdgeInsets.only(bottom: XSpace.sm),
      child: Column(
        children: [
          XPriceDetails(
            itemCount: cart.totalQuantity,
            totalMrp: cart.totalMrp.toDouble(),
            discount: cart.totalDiscount,
            delivery: 0,
            showDelivery: false,
            platformFee: cart.platformFee.toDouble(),
            total: cart.grandTotal,
            totalLabel: 'Total (excl. delivery)',
          ),
          const SizedBox(height: XSpace.sm),
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 14, color: XColors.muted),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Delivery charges (if any) are calculated for your address at checkout.',
                  style: TextStyle(fontSize: 12, color: XColors.muted, height: 1.35),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
