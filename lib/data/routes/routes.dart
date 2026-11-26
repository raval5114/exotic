import 'package:exotic/view/productViewer/productViewer.dart';
import 'package:exotic/view/productgrid/productgridViewer.dart';
import 'package:exotic/view/reviews/ReviewScreen.dart';
import 'package:exotic/data/providers/reviews_provider.dart';
import 'package:exotic/Test/product_showing_testing.dart';
import 'package:exotic/view/homescreen/sections/profile.dart';
import 'package:exotic/view/offersAndCoupens/offersAndCoupens.dart';
import 'package:exotic/view/searchProduct/searchProduct.dart';
import 'package:exotic/view/splashscreen/splashScreen.dart';
import 'package:exotic/view/Address/addAdress.dart';
import 'package:exotic/view/Address/viewAddress.dart';
import 'package:exotic/view/Address/updateAddress.dart';
import 'package:exotic/data/models/address_model.dart';
import 'package:exotic/features/checkout/checkout_controller.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:exotic/features/checkout/checkout_screen.dart';
import 'package:exotic/features/checkout/order_result_screen.dart';
import 'package:exotic/features/orders/order_detail_screen.dart';
import 'package:exotic/features/orders/orders_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:exotic/view/auth/auth_main.dart';
import 'package:exotic/view/homescreen/homescreen.dart';
import 'package:exotic/view/homescreen/sections/cart.dart';
import 'package:exotic/view/homescreen/sections/categories.dart';
import 'package:exotic/view/homescreen/sections/homescreen.dart';
import 'package:exotic/view/wishlist/wishlist.dart';

const String appInitialLocation = '/';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final goRoutes = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: appInitialLocation,
  routes: [
    GoRoute(path: '/', builder: (context, state) => Splashscreen()),
    GoRoute(path: '/addAddress', builder: (context, state) => AddAddress()),
    GoRoute(path: '/viewAddress', builder: (context, state) => ViewAddress()),
    GoRoute(
      path: '/updateAddress',
      builder: (context, state) {
        final address = state.extra as Address;
        return UpdateAddress(address: address);
      },
    ),
    //testing routes
    GoRoute(path: '/test', builder: (context, state) => SearchProductTesting()),
    GoRoute(
      path: '/ProductsViewer',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return ProductViewer(
          url: extra['url'] as String,
          title: extra['title'] as String,
        );
      },
    ),
    GoRoute(
      path: '/productGrid',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return ProductGridViewer(
          title: extra['title'] as String,
          items: (extra['items'] as List).cast<Map<String, dynamic>>(),
        );
      },
    ),
    GoRoute(
      path: '/reviews',
      builder: (context, state) {
        final provider = state.extra as ReviewsProvider;
        return ReviewScreen(reviewsProvider: provider);
      },
    ),
    // Auth screen (entry point)
    GoRoute(path: '/auth', builder: (context, state) => AuthMainScreen()),
    GoRoute(
      path: '/productsTesting',
      builder: (context, state) => SearchProductTesting(),
    ),
    GoRoute(
      path: '/searchProductPage',
      builder: (context, state) => SearchProductPage(),
    ),
    GoRoute(path: '/wishlist', builder: (context, state) => WishlistScreen()),
    GoRoute(path: '/orderList', builder: (context, state) => const OrdersScreen()),
    GoRoute(
      path: '/order/:orderNo',
      builder: (context, state) => OrderDetailScreen(orderNo: state.pathParameters['orderNo'] ?? ''),
    ),
    // Checkout → Payment → Result
    GoRoute(
      path: '/checkout',
      builder: (context, state) => CheckoutScreen(
        request: state.extra is CheckoutRequest
            ? state.extra as CheckoutRequest
            : const CheckoutRequest.cart(),
      ),
    ),
    GoRoute(
      path: '/order-result',
      builder: (context, state) {
        final outcome = state.extra;
        if (outcome is! OrderOutcome) return const OrdersScreen();
        return OrderResultScreen(outcome: outcome);
      },
    ),
    // Shell for main app navigation with bottom navigation
    ShellRoute(
      builder:
          (context, state, child) =>
              Homescreen(location: state.uri.toString(), child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => HomeScreen(),
          routes: [
            GoRoute(
              path: 'orders',
              parentNavigatorKey: rootNavigatorKey,
              builder: (context, state) => const OrdersScreen(),
              routes: [
                GoRoute(
                  path: ':orderNo',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (context, state) =>
                      OrderDetailScreen(orderNo: state.pathParameters['orderNo'] ?? ''),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/categories',
          builder: (context, state) => CategoriesScreen(),
        ),
        GoRoute(path: '/cart', builder: (context, state) => CartScreen()),
        GoRoute(path: '/profile', builder: (context, state) => ProfileScreen()),
      ],
    ),
    GoRoute(
      path: '/coupensAndOffers',
      builder: (context, state) => OffersandCoupens(),
    ),
    GoRoute(
      path: '/dynamicRoute',
      builder: (context, state) {
        final builder = state.extra as Widget Function();
        return builder();
      },
    ),
  ],
);
