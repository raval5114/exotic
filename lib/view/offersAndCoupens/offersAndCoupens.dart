import 'package:exotic/core/ui/xui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Coupons & offers.
/// The previous screen showed six hard-coded scratch cards that did nothing;
/// until a real coupon API exists we show an honest empty state instead.
class OffersandCoupens extends StatelessWidget {
  const OffersandCoupens({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: xAppBar(context, title: 'Coupons & Offers'),
      body: XEmptyView(
        icon: Icons.local_offer_outlined,
        title: 'No coupons right now',
        subtitle: 'New offers and coupons will appear here. Keep an eye on this space!',
        actionLabel: 'Continue shopping',
        onAction: () => context.go('/home'),
      ),
    );
  }
}
