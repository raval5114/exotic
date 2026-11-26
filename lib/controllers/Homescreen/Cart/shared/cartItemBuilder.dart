import 'dart:async';

import 'package:exotic/controllers/Homescreen/Cart/shared/src/cartTile.dart';
import 'package:exotic/core/nav.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/blocs/cart/bloc/cart_bloc.dart';
import 'package:exotic/data/blocs/wishList/bloc/wishlist_bloc.dart';
import 'package:exotic/data/blocs/wishList/bloc/wishlist_event.dart';
import 'package:exotic/data/models/cart.dart';
import 'package:exotic/data/providers/cart_provider.dart';
import 'package:exotic/data/providers/user_provider.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CartItemBuilder extends StatefulWidget {
  const CartItemBuilder({super.key});

  @override
  State<CartItemBuilder> createState() => _CartItemBuilderState();
}

class _CartItemBuilderState extends State<CartItemBuilder> {
  // One debounce timer per cart line so quick taps on different items don't cancel each other.
  final Map<int, Timer> _timers = {};
  final Map<int, int> _pendingDelta = {};

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    super.dispose();
  }

  void _queueQty(int cartId, int delta) {
    _pendingDelta[cartId] = (_pendingDelta[cartId] ?? 0) + delta;
    _timers[cartId]?.cancel();
    _timers[cartId] = Timer(const Duration(milliseconds: 450), () {
      final d = _pendingDelta.remove(cartId) ?? 0;
      if (d == 0 || !mounted) return;
      final action = d > 0 ? ActionType.increase : ActionType.decrease;
      for (var i = 0; i < d.abs(); i++) {
        context.read<CartBloc>().add(CartUpdateEvent(cartid: '$cartId', action: action));
      }
    });
  }

  void _onAdd(Cart c) {
    if (c.quantity >= 10) {
      xToast(context, 'You can buy up to 10 units of this item');
      return;
    }
    context.read<CartProvider>().addQuantity(c.cartId);
    _queueQty(c.cartId, 1);
  }

  void _onMinus(Cart c) {
    if (c.quantity <= 1) return;
    context.read<CartProvider>().minusQuantity(c.cartId);
    _queueQty(c.cartId, -1);
  }

  Future<void> _onRemove(Cart c) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(XSpace.xl, XSpace.xl, XSpace.xl, XSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Remove item',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: XColors.text)),
              const SizedBox(height: 6),
              const Text('Are you sure you want to remove this item from your cart?',
                  style: TextStyle(fontSize: 13, color: XColors.muted, height: 1.4)),
              const SizedBox(height: XSpace.xl),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheet, 'save'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: XColors.text,
                          side: const BorderSide(color: XColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Save for later', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  const SizedBox(width: XSpace.md),
                  Expanded(
                    child: XPrimaryButton(
                      label: 'Remove',
                      onPressed: () => Navigator.pop(sheet, 'remove'),
                      height: 46,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'save') {
      _onSaveForLater(c);
    } else {
      context.read<CartBloc>().add(CartDeletingEvent(cartid: '${c.cartId}'));
    }
  }

  void _onSaveForLater(Cart c) {
    final user = context.read<UserProvider>().user;
    if (user == null || user.customerId == 0) return;
    context.read<WishlistBloc>().add(AddWishlistEvent(cid: user.customerId, pid: c.productId));
    context.read<CartBloc>().add(CartDeletingEvent(cartid: '${c.cartId}'));
    xToast(context, 'Moved to your wishlist');
  }

  void _onBuyNow(Cart c) {
    context.push('/checkout', extra: CheckoutRequest.cart(cartIds: [c.cartId]));
  }

  void _cartBlocListener(BuildContext context, CartState state) {
    if (state is CartErrorState) {
      xToast(context, 'Could not update your cart. Please try again.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<CartProvider>().cartProducts;
    if (products.isEmpty) return const SizedBox.shrink();

    return BlocListener<CartBloc, CartState>(
      listener: _cartBlocListener,
      child: Column(
        children: [
          for (final p in products)
            CartTile(
              key: ValueKey(p.cartId),
              item: p,
              onTap: () => openProduct(context, p.productId),
              onRemove: () => _onRemove(p),
              onSaveForLater: () => _onSaveForLater(p),
              onBuyNow: () => _onBuyNow(p),
              onAdd: () => _onAdd(p),
              onMinus: () => _onMinus(p),
            ),
        ],
      ),
    );
  }
}
