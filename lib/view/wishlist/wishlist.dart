import 'package:exotic/core/ui/xui.dart';
import 'package:go_router/go_router.dart';
import 'package:exotic/controllers/wishlist/wishlist.dart';
import 'package:flutter/material.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: xAppBar(
        context,
        title: 'My Wishlist',
        onBack: () => context.canPop() ? context.pop() : context.go('/home'),
        actions: [
          IconButton(
            tooltip: 'Cart',
            icon: const Icon(Icons.shopping_cart_outlined, color: XColors.text),
            onPressed: () => context.go('/cart'),
          ),
        ],
      ),
      body: WishlistComponent(),
    );
  }
}
