import 'package:exotic/controllers/Homescreen/Cart/shared/cartBottomNavbarComponent.dart';
import 'package:exotic/controllers/Homescreen/Cart/shared/cartItemBuilder.dart';
import 'package:exotic/controllers/Homescreen/Cart/shared/cartItemsDetails.dart';
import 'package:exotic/controllers/Homescreen/widgets/homepageItemShowingSection.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/providers/address_provider.dart';
import 'package:exotic/data/blocs/cart/bloc/cart_bloc.dart';
import 'package:exotic/data/models/Interaction/interactions.dart';
import 'package:exotic/data/models/cart.dart';
import 'package:exotic/data/providers/cart_provider.dart';
import 'package:exotic/data/providers/interaction_provider.dart';
import 'package:exotic/data/providers/user_provider.dart';
import 'package:exotic/features/ads/sponsored_slot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class CartComponent extends StatefulWidget {
  const CartComponent({super.key});

  @override
  State<CartComponent> createState() => _CartComponentState();
}

class _CartComponentState extends State<CartComponent> {
  String? cid;
  @override
  void initState() {
    super.initState();
    cid = context.read<UserProvider>().user!.customerId.toString();

    context.read<CartBloc>().add(CartFetchingEvent(cid: cid!));
    context.read<InteractionProvider>().addInteraction(
      interactionType: InteractionType.cartPage,
      pageName: 'Cart Page',
    );
  }

  Widget emptyCartWidget({required VoidCallback onShopNow}) {
    return XEmptyView(
      icon: Icons.shopping_cart_outlined,
      title: 'Your cart is empty',
      subtitle: 'Add items you love to your cart and buy them whenever you are ready.',
      actionLabel: 'Shop now',
      onAction: onShopNow,
    );
  }

  Widget _buildCartShimmer() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          children: [
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 3,
              itemBuilder: (context, index) {
                return Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool isloaded = false;
  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> recentItems =
        context.read<InteractionProvider>().productInteractionsAsJson;

    return BlocConsumer<CartBloc, CartState>(
      listener: (context, state) {
        // TODO: implement listener
        if (state is CartFetchingSuccessState) {
          final Map<String, dynamic> data = state.data;

          final List<Cart> products =
              (data['data']['cart_items'] as List)
                  .map((e) => Cart.fromJson(e as Map<String, dynamic>))
                  .toList();

          context.read<CartProvider>().updateFromApi(
            products: products,
            totalMrp:
                (data['data']['summary']['total_mrp'] as num?)?.toInt() ?? 0,
            totalDiscount:
                (data['data']['summary']['total_discount'] as num?)
                    ?.toDouble() ??
                0.0,
            platformFee:
                (data['data']['summary']['platform_fee'] as num?)?.toInt() ?? 0,
            grandTotal:
                (data['data']['summary']['grand_total'] as num?)?.toDouble() ??
                0.0,
          );
        }
        if (state is CartDeletationSuccessState) {
          context.read<CartProvider>().removeCart(state.CartId);
        }
      },
      builder: (context, state) {
        bool isLoading = state is CartLoadingState || state is CartInitial;
        bool isCartEmpty = context.watch<CartProvider>().cartProducts.isEmpty;

        Widget bodyContent;
        if (isLoading && isCartEmpty) {
          bodyContent = _buildCartShimmer();
        } else if (isCartEmpty) {
          bodyContent = emptyCartWidget(
            onShopNow: () {
              context.go('/home');
            },
          );
        } else {
          bodyContent = RefreshIndicator(
            color: XColors.primary,
            onRefresh: () async {
              context.read<CartBloc>().add(CartFetchingEvent(cid: cid!));
            },
            child: ListView(
              padding: const EdgeInsets.only(bottom: XSpace.lg),
              children: [
                const _DeliverToStrip(),
                const SponsoredSlot(page: 'cart', position: 'top', limit: 6),
                const CartItemBuilder(),
                const SponsoredSlot(page: 'cart', position: 'middle', limit: 6),
                const CartPriceingComponent(),
                if (recentItems.isNotEmpty)
                  Container(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: XSpace.sm),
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
                  ),
                const SponsoredSlot(page: 'cart', position: 'bottom', limit: 6),
                const _SafetyNote(),
              ],
            ),
          );
        }

        final count = context.watch<CartProvider>().totalQuantity;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            title: Text(
              count > 0 ? 'My Cart ($count)' : 'My Cart',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: XColors.text),
            ),
            actions: [
              IconButton(
                tooltip: 'Wishlist',
                icon: const Icon(Icons.favorite_border_rounded, color: XColors.text),
                onPressed: () => context.push('/wishlist'),
              ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: XColors.divider),
            ),
          ),
          backgroundColor: XColors.bg,
          body: bodyContent,
          bottomNavigationBar:
              context.watch<CartProvider>().cartProducts.isNotEmpty
                  ? const CartBottomNavigationBarComponent()
                  : const SizedBox.shrink(),
        );
      },
    );
  }
}

class AnimatedEmptyCartIcon extends StatefulWidget {
  const AnimatedEmptyCartIcon({super.key});

  @override
  State<AnimatedEmptyCartIcon> createState() => _AnimatedEmptyCartIconState();
}

class _AnimatedEmptyCartIconState extends State<AnimatedEmptyCartIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: -10, end: 10).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF9747FF).withOpacity(0.08),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF9747FF).withOpacity(0.15),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(
              Icons.shopping_cart_outlined,
              size: 40,
              color: Color(0xFF9747FF),
            ),
          ),
        );
      },
    );
  }
}


/// "Deliver to" strip (Flipkart style) — shows the default address.
class _DeliverToStrip extends StatelessWidget {
  const _DeliverToStrip();

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AddressProvider>().defaultAddress;
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: XSpace.sm),
      padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.md, XSpace.md, XSpace.md),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, size: 20, color: XColors.primary),
          const SizedBox(width: XSpace.sm),
          Expanded(
            child: a == null
                ? const Text('Add a delivery address at checkout',
                    style: TextStyle(fontSize: 13, color: XColors.textBody))
                : Text.rich(
                    TextSpan(children: [
                      const TextSpan(text: 'Deliver to: ', style: TextStyle(color: XColors.muted)),
                      TextSpan(
                        text: '${a.caName ?? ''}, ${a.caPincode ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: XColors.text),
                      ),
                      TextSpan(
                        text: '  ${[a.caLocality, a.caCity].where((e) => (e ?? '').isNotEmpty).join(', ')}',
                        style: const TextStyle(color: XColors.muted),
                      ),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
          ),
          TextButton(
            onPressed: () => context.push('/viewAddress'),
            style: TextButton.styleFrom(foregroundColor: XColors.primary, minimumSize: const Size(0, 32)),
            child: const Text('Change', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _SafetyNote extends StatelessWidget {
  const _SafetyNote();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: XSpace.xl, vertical: XSpace.lg),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, color: XColors.muted, size: 24),
          SizedBox(width: XSpace.md),
          Expanded(
            child: Text(
              'Safe and secure payments. Easy returns. 100% authentic products.',
              style: TextStyle(fontSize: 12, color: XColors.muted, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
