import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/providers/cart_provider.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Sticky "Place Order" bar of the cart.
class CartBottomNavigationBarComponent extends StatelessWidget {
  const CartBottomNavigationBarComponent({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    if (!cart.hasData || cart.cartProducts.isEmpty) return const SizedBox.shrink();
    return XPriceActionBar(
      amount: cart.grandTotal,
      strikeAmount: cart.totalMrp.toDouble(),
      actionLabel: 'Place Order',
      onAction: () => context.push('/checkout', extra: const CheckoutRequest.cart()),
    );
  }
}
