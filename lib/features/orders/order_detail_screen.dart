import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/core/nav.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/features/orders/order_action_sheets.dart';
import 'package:exotic/features/orders/order_models.dart';
import 'package:exotic/features/orders/order_status_style.dart';
import 'package:exotic/features/orders/orders_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Order details — per-item tracking timeline, cancel / return, address,
/// payment and price breakdown.
class OrderDetailScreen extends StatefulWidget {
  final String orderNo;
  const OrderDetailScreen({super.key, required this.orderNo});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _repo = OrdersRepository();
  Order? _order;
  String? _error;
  bool _loading = true;
  bool _acting = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _order == null;
      _error = null;
    });
    try {
      final o = await _repo.detail(widget.orderNo);
      if (!mounted) return;
      setState(() {
        _order = o;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _cancel(OrderItem it) async {
    final r = await showReasonSheet(
      context,
      title: 'Cancel item',
      subtitle: it.name,
      reasons: kCancelReasons,
      confirmLabel: 'Cancel item',
      confirmColor: XColors.danger,
    );
    if (r == null || !mounted) return;
    setState(() => _acting = true);
    try {
      final msg = await _repo.cancel(voPk: it.voPk, reason: r.reason, comment: r.comment);
      _changed = true;
      if (mounted) xToast(context, msg);
      await _load();
    } on ApiException catch (e) {
      if (mounted) xToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _return(OrderItem it) async {
    final r = await showReasonSheet(
      context,
      title: 'Return item',
      subtitle: it.returnTill != null ? 'Return window closes on ${it.returnTill}' : it.name,
      reasons: kReturnReasons,
      confirmLabel: 'Submit request',
      askType: true,
      replaceable: it.replaceable,
    );
    if (r == null || !mounted) return;
    setState(() => _acting = true);
    try {
      final msg = await _repo.requestReturn(
        orderItemId: it.orderItemId,
        type: r.type,
        reason: r.reason,
        comment: r.comment,
      );
      _changed = true;
      if (mounted) xToast(context, msg);
      await _load();
    } on ApiException catch (e) {
      if (mounted) xToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _track(OrderItem it) async {
    final url = it.trackingUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) xToast(context, 'Could not open tracking link', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: XColors.bg,
        appBar: xAppBar(
          context,
          title: 'Order Details',
          onBack: () => Navigator.of(context).pop(_changed),
        ),
        body: Stack(
          children: [
            if (_loading)
              ListView(
                padding: const EdgeInsets.all(XSpace.lg),
                children: const [
                  XSkeleton(height: 60, radius: 10),
                  SizedBox(height: XSpace.md),
                  XSkeleton(height: 240, radius: 10),
                  SizedBox(height: XSpace.md),
                  XSkeleton(height: 110, radius: 10),
                  SizedBox(height: XSpace.md),
                  XSkeleton(height: 160, radius: 10),
                ],
              )
            else if (_error != null && o == null)
              XErrorView(message: _error!, onRetry: _load)
            else if (o != null)
              RefreshIndicator(
                color: XColors.primary,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.only(bottom: XSpace.xxl),
                  children: [
                    _header(o),
                    for (final it in o.items) _itemCard(it),
                    if (o.address != null) _addressCard(o),
                    _paymentCard(o),
                    const SizedBox(height: XSpace.sm),
                    Center(
                      child: Text(
                        'Need help with this order? Write to support@xotic.in',
                        style: TextStyle(fontSize: 12, color: XColors.muted.withValues(alpha: 0.9)),
                      ),
                    ),
                  ],
                ),
              ),
            if (_acting)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0x33000000),
                  child: Center(child: CircularProgressIndicator(color: XColors.primary)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(Order o) {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: XSpace.sm),
      padding: const EdgeInsets.symmetric(horizontal: XSpace.lg, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Order ID  ', style: TextStyle(fontSize: 12, color: XColors.muted)),
                    Flexible(
                      child: Text(o.orderNo,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: XColors.text)),
                    ),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: o.orderNo));
                        xToast(context, 'Order ID copied');
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.copy_rounded, size: 15, color: XColors.primary),
                      ),
                    ),
                  ],
                ),
                if (o.placedAt != null)
                  Text('Placed on ${o.placedAt}', style: const TextStyle(fontSize: 12, color: XColors.muted)),
              ],
            ),
          ),
          XTag(o.statusLabel, color: OrderStatusStyle.of(o.status).color, bg: OrderStatusStyle.of(o.status).bg),
        ],
      ),
    );
  }

  Widget _itemCard(OrderItem it) {
    final st = OrderStatusStyle.of(it.status);
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: XSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => openProduct(context, it.productId),
            child: Padding(
              padding: const EdgeInsets.all(XSpace.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, color: XColors.text, height: 1.3)),
                        const SizedBox(height: 4),
                        Text(
                          [
                            'Qty ${it.quantity}',
                            if (it.sellerName.isNotEmpty) 'Seller: ${it.sellerName}',
                          ].join('  ·  '),
                          style: const TextStyle(fontSize: 12, color: XColors.muted),
                        ),
                        const SizedBox(height: 8),
                        Text(inr(it.total),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: XColors.text)),
                      ],
                    ),
                  ),
                  const SizedBox(width: XSpace.md),
                  XThumb(url: it.image, size: 72),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: XColors.divider),
          Padding(
            padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.lg, XSpace.lg, XSpace.sm),
            child: _Timeline(steps: it.steps, color: st.color),
          ),
          if (it.courier != null || it.awb != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(XSpace.lg, 0, XSpace.lg, XSpace.sm),
              child: Text(
                [if (it.courier != null) it.courier!, if (it.awb != null) 'AWB ${it.awb}'].join('  ·  '),
                style: const TextStyle(fontSize: 12, color: XColors.muted),
              ),
            ),
          if (it.returnStatus != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(XSpace.lg, 0, XSpace.lg, XSpace.sm),
              child: XTag(
                '${it.returnType == 'replacement' ? 'Replacement' : 'Return'} request: ${it.returnStatus}',
                color: XColors.warning,
                bg: XColors.warningSoft,
              ),
            ),
          if (it.canCancel || it.canReturn || it.trackingUrl != null) ...[
            const Divider(height: 1, color: XColors.divider),
            IntrinsicHeight(
              child: Row(
                children: [
                  if (it.trackingUrl != null)
                    _action('Track shipment', Icons.near_me_outlined, () => _track(it)),
                  if (it.trackingUrl != null && (it.canCancel || it.canReturn))
                    const VerticalDivider(width: 1, color: XColors.divider),
                  if (it.canCancel) _action('Cancel', Icons.close_rounded, () => _cancel(it), danger: true),
                  if (it.canReturn) _action('Return', Icons.assignment_return_outlined, () => _return(it)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _action(String label, IconData icon, VoidCallback onTap, {bool danger = false}) {
    final c = danger ? XColors.danger : XColors.primary;
    return Expanded(
      child: InkWell(
        onTap: _acting ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: c),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addressCard(Order o) {
    final a = o.address!;
    return XSection(
      title: 'Delivery address',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: XColors.text)),
          const SizedBox(height: 4),
          Text(a.full, style: const TextStyle(fontSize: 13, color: XColors.textBody, height: 1.4)),
          if (a.phone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Phone: ${a.phone}', style: const TextStyle(fontSize: 13, color: XColors.textBody)),
          ],
        ],
      ),
    );
  }

  Widget _paymentCard(Order o) {
    final p = o.price;
    return XSection(
      title: 'Payment',
      child: Column(
        children: [
          Row(
            children: [
              Icon(o.payment.mode == 'cod' ? Icons.payments_outlined : Icons.account_balance_wallet_outlined,
                  size: 20, color: XColors.muted),
              const SizedBox(width: XSpace.sm),
              Expanded(
                child: Text(o.payment.label,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: XColors.text)),
              ),
              XTag(
                o.payment.statusLabel,
                color: o.payment.status == 'paid' ? XColors.success : XColors.warning,
                bg: o.payment.status == 'paid' ? XColors.successSoft : XColors.warningSoft,
              ),
            ],
          ),
          if (p != null) ...[
            const SizedBox(height: XSpace.md),
            const Divider(height: 1, color: XColors.divider),
            const SizedBox(height: XSpace.sm),
            XPriceDetails(
              itemCount: o.items.length,
              totalMrp: p.totalMrp,
              discount: p.discount,
              delivery: p.delivery,
              platformFee: p.platformFee,
              total: p.total,
              totalLabel: o.payment.mode == 'cod' && o.payment.status != 'paid' ? 'Amount payable' : 'Total paid',
            ),
            if (p.cancelledAmount > 0)
              Padding(
                padding: const EdgeInsets.only(top: XSpace.sm),
                child: Text(
                  '${inr(p.cancelledAmount)} for cancelled items'
                  '${o.payment.status == 'paid' ? ' will be refunded to your original payment method.' : ' will not be charged.'}',
                  style: const TextStyle(fontSize: 12, color: XColors.muted, height: 1.35),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Vertical tracking timeline (Flipkart style).
class _Timeline extends StatelessWidget {
  final List<OrderStep> steps;
  final Color color;
  const _Timeline({required this.steps, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(steps.length, (i) {
        final s = steps[i];
        final last = i == steps.length - 1;
        final nextDone = !last && steps[i + 1].done;
        final dot = s.done ? color : XColors.border;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Column(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: s.done ? dot : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: dot, width: 2),
                      ),
                      child: s.done ? const Icon(Icons.check, size: 9, color: Colors.white) : null,
                    ),
                    if (!last)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          color: nextDone ? color : XColors.border,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: XSpace.md),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: last ? 4 : 18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: s.done ? FontWeight.w700 : FontWeight.w500,
                            color: s.done ? XColors.text : XColors.faint,
                          ),
                        ),
                      ),
                      if (s.date != null)
                        Text(s.date!, style: const TextStyle(fontSize: 12, color: XColors.muted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
