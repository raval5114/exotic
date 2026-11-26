import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/blocs/cart/bloc/cart_bloc.dart';
import 'package:exotic/data/providers/user_provider.dart';
import 'package:exotic/features/checkout/checkout_controller.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Shown after COD placement or online payment (success / pending).
class OrderResultScreen extends StatefulWidget {
  final OrderOutcome outcome;
  const OrderResultScreen({super.key, required this.outcome});

  @override
  State<OrderResultScreen> createState() => _OrderResultScreenState();
}

class _OrderResultScreenState extends State<OrderResultScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void initState() {
    super.initState();
    if (widget.outcome.isSuccess) HapticFeedback.mediumImpact();
    // Ordered items were removed from the cart on the server — refresh it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cid = context.read<UserProvider>().user?.customerId ?? 0;
      if (cid > 0) context.read<CartBloc>().add(CartFetchingEvent(cid: '$cid'));
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.outcome;
    final pending = o.type == OrderOutcomeType.pending;
    final title = pending
        ? 'Confirming your payment'
        : (o.method == PayMethod.cod ? 'Order placed!' : 'Payment successful!');
    final subtitle = pending
        ? o.message
        : 'Thank you for shopping with Xotic. We\'ll send you updates as your order moves.';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: XColors.muted),
                  onPressed: () => context.go('/home'),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: XSpace.xxl),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      ScaleTransition(
                        scale: CurvedAnimation(parent: _anim, curve: Curves.elasticOut),
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: pending ? XColors.warningSoft : XColors.successSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            pending ? Icons.hourglass_top_rounded : Icons.check_rounded,
                            size: 52,
                            color: pending ? XColors.warning : XColors.success,
                          ),
                        ),
                      ),
                      const SizedBox(height: XSpace.xxl),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: XColors.text)),
                      const SizedBox(height: XSpace.sm),
                      Text(subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, color: XColors.muted, height: 1.45)),
                      const SizedBox(height: XSpace.xxl),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(XSpace.lg),
                        decoration: BoxDecoration(
                          color: XColors.bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            if (o.orderNo != null) _row(context, 'Order ID', o.orderNo!, copy: true),
                            _row(context, o.method == PayMethod.cod ? 'Amount to pay' : 'Amount paid', inr(o.amount)),
                            _row(context, 'Payment', o.method == PayMethod.cod ? 'Cash on Delivery' : 'Online'),
                            if (!pending && o.deliveryBy != null) _row(context, 'Expected delivery', o.deliveryBy!),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(XSpace.xl, XSpace.md, XSpace.xl, XSpace.lg),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: XPrimaryButton(
                        label: o.orderNo != null && !pending ? 'View order details' : 'Go to My Orders',
                        onPressed: () => o.orderNo != null && !pending
                            ? context.go('/home/orders/${o.orderNo}')
                            : context.go('/home/orders'),
                      ),
                    ),
                    const SizedBox(height: XSpace.sm),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: TextButton(
                        onPressed: () => context.go('/home'),
                        style: TextButton.styleFrom(foregroundColor: XColors.primary),
                        child: const Text('Continue shopping', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String k, String v, {bool copy = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(k, style: const TextStyle(fontSize: 13, color: XColors.muted)),
          const SizedBox(width: XSpace.md),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: XColors.text)),
          ),
          if (copy)
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: v));
                xToast(context, 'Order ID copied');
              },
              child: const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(Icons.copy_rounded, size: 16, color: XColors.primary),
              ),
            ),
        ],
      ),
    );
  }
}
