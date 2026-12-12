import 'dart:math';

import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/features/checkout/cashfree_service.dart';
import 'package:exotic/features/checkout/checkout_models.dart';
import 'package:exotic/features/checkout/checkout_repository.dart';
import 'package:flutter/foundation.dart';

enum CheckoutPhase { loading, ready, error }

enum OrderOutcomeType { placed, paid, pending, failed, priceChanged, blocked, error }

class OrderOutcome {
  final OrderOutcomeType type;
  final String message;
  final String? orderNo;
  final double amount;
  final PayMethod method;
  final String? deliveryBy;

  const OrderOutcome(
    this.type, {
    this.message = '',
    this.orderNo,
    this.amount = 0,
    this.method = PayMethod.online,
    this.deliveryBy,
  });

  bool get isSuccess => type == OrderOutcomeType.placed || type == OrderOutcomeType.paid;
}

/// Drives the whole checkout: summary → address → payment → order.
class CheckoutController extends ChangeNotifier {
  final CheckoutRepository _repo;
  CheckoutRequest request;

  CheckoutController({required this.request, CheckoutRepository? repo})
      : _repo = repo ?? CheckoutRepository();

  CheckoutPhase phase = CheckoutPhase.loading;
  CheckoutSummary? summary;
  String? errorMessage;
  bool refreshing = false;
  bool busy = false; // placing / paying / verifying
  String busyLabel = '';
  PayMethod method = PayMethod.online;
  int? _addressId;

  /// Coupon / seller code the customer applied (sent with every summary + the order).
  String? couponCode;
  String? couponMessage;
  bool couponError = false;
  bool applyingCoupon = false;

  // Pending online payment (for "Retry payment")
  PlaceOrderResult? _pendingPayment;
  PlaceOrderResult? get pendingPayment => _pendingPayment;

  String _idemKey = _newKey();
  static String _newKey() =>
      '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(1 << 30)}';

  CheckoutAddress? get address => summary?.address;
  bool get codAvailable => summary?.cod.available ?? false;

  double get payable {
    final s = summary;
    if (s == null) return 0;
    return method == PayMethod.cod ? s.cod.total : s.online.total;
  }

  /// Seller offers + coupon rows for the selected payment method.
  List<MapEntry<String, double>> get discountRows =>
      summary?.price.discountRows(cod: method == PayMethod.cod) ?? const [];

  double get deliveryForMethod {
    final s = summary;
    if (s == null) return 0;
    return method == PayMethod.cod ? s.cod.delivery : s.online.delivery;
  }

  Future<void> load({bool silent = false}) async {
    if (silent) {
      refreshing = true;
    } else {
      phase = CheckoutPhase.loading;
      errorMessage = null;
    }
    notifyListeners();
    try {
      final s = await _repo.summary(request, addressId: _addressId, couponCode: couponCode);
      summary = s;
      // The code can stop working (quantity / address changed, offer used up) → drop it and say why
      if (couponCode != null && s.coupon != null && !s.coupon!.applied) {
        couponMessage = s.coupon!.message;
        couponError = true;
        couponCode = null;
        summary = await _repo.summary(request, addressId: _addressId);
      }
      _addressId = s.address?.id;
      if (method == PayMethod.cod && !s.cod.available) method = PayMethod.online;
      phase = CheckoutPhase.ready;
    } on ApiException catch (e) {
      if (!silent || summary == null) {
        phase = CheckoutPhase.error;
        errorMessage = e.message;
      } else {
        errorMessage = e.message;
      }
    } catch (e, st) {
      debugPrint('Checkout summary failed: $e\n$st');
      phase = CheckoutPhase.error;
      errorMessage = 'Something went wrong. Please try again.';
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  /// Applies a Xotic coupon or a seller code. Returns true when it was applied.
  Future<bool> applyCoupon(String raw) async {
    final code = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (code.isEmpty) {
      couponMessage = 'Please enter a coupon code.';
      couponError = true;
      notifyListeners();
      return false;
    }
    applyingCoupon = true;
    couponMessage = null;
    notifyListeners();
    try {
      final s = await _repo.summary(request, addressId: _addressId, couponCode: code);
      final r = s.coupon;
      if (r != null && r.applied) {
        couponCode = r.code;
        couponMessage = r.message;
        couponError = false;
        summary = s;
        _resetAttempt();
        return true;
      }
      couponMessage = r?.message ?? 'Coupon $code is not valid.';
      couponError = true;
      return false;
    } on ApiException catch (e) {
      couponMessage = e.message;
      couponError = true;
      return false;
    } finally {
      applyingCoupon = false;
      notifyListeners();
    }
  }

  Future<void> removeCoupon() async {
    couponCode = null;
    couponMessage = 'Coupon removed.';
    couponError = false;
    _resetAttempt();
    await load(silent: true);
  }

  Future<void> selectAddress(int addressId) async {
    if (addressId == _addressId) return;
    _addressId = addressId;
    _resetAttempt();
    await load(silent: true);
  }

  Future<void> changeQuantity(int q) async {
    if (!request.isBuyNow) return;
    request = request.withQuantity(q.clamp(1, 10));
    _resetAttempt();
    await load(silent: true);
  }

  void selectMethod(PayMethod m) {
    if (m == method) return;
    if (m == PayMethod.cod && !codAvailable) return;
    method = m;
    _resetAttempt();
    notifyListeners();
  }

  void _resetAttempt() {
    _idemKey = _newKey();
    _pendingPayment = null;
  }

  void _setBusy(bool v, [String label = '']) {
    busy = v;
    busyLabel = label;
    notifyListeners();
  }

  /// Places the order and (for online) runs the Cashfree payment.
  Future<OrderOutcome> placeOrder() async {
    final s = summary;
    if (s == null || busy) return const OrderOutcome(OrderOutcomeType.error, message: 'Please wait…');
    if (s.address == null) {
      return const OrderOutcome(OrderOutcomeType.blocked, message: 'Please add a delivery address');
    }
    if (!s.canPlaceOrder) {
      return OrderOutcome(OrderOutcomeType.blocked,
          message: s.blockers.isNotEmpty ? s.blockers.first : 'Unable to place this order');
    }

    _setBusy(true, method == PayMethod.cod ? 'Placing your order…' : 'Opening secure payment…');
    try {
      final placed = await _repo.place(
        req: request,
        addressId: s.address!.id,
        method: method,
        expectedTotal: payable,
        idempotencyKey: _idemKey,
        couponCode: couponCode,
      );

      if (placed.method == PayMethod.cod) {
        _setBusy(false);
        return OrderOutcome(
          OrderOutcomeType.placed,
          orderNo: placed.orderNo,
          amount: placed.amount,
          method: PayMethod.cod,
          deliveryBy: placed.deliveryBy ?? s.deliveryBy,
          message: 'Order placed',
        );
      }

      _pendingPayment = placed;
      return await _runPayment(placed);
    } on ApiException catch (e) {
      _setBusy(false);
      if (e.code == 'COUPON_INVALID') {
        couponCode = null;
        couponMessage = e.message;
        couponError = true;
      }
      if (e.code == 'PRICE_CHANGED' || e.code == 'CANNOT_PLACE' || e.code == 'COUPON_INVALID') {
        final sum = e.body['summary'];
        if (sum is Map) {
          summary = CheckoutSummary.fromJson(sum.cast<String, dynamic>());
          notifyListeners();
        }
        return OrderOutcome(
          e.code == 'PRICE_CHANGED' || e.code == 'COUPON_INVALID' ? OrderOutcomeType.priceChanged : OrderOutcomeType.blocked,
          message: e.message,
        );
      }
      return OrderOutcome(OrderOutcomeType.error, message: e.message);
    } catch (e, st) {
      debugPrint('Place order failed: $e\n$st');
      _setBusy(false);
      return const OrderOutcome(OrderOutcomeType.error, message: 'Something went wrong. Please try again.');
    }
  }

  /// Re-opens the payment sheet for the same order (after a failure / cancel).
  Future<OrderOutcome> retryPayment() async {
    final p = _pendingPayment;
    if (p == null || p.paymentSessionId == null) return placeOrder();
    return _runPayment(p);
  }

  Future<OrderOutcome> _runPayment(PlaceOrderResult placed) async {
    _setBusy(true, 'Opening secure payment…');
    final sdk = await CashfreeService.instance.pay(
      orderNo: placed.orderNo,
      paymentSessionId: placed.paymentSessionId!,
      environment: placed.environment,
    );
    _setBusy(true, 'Confirming your payment…');

    // Always trust the server, never the SDK callback alone.
    PaymentVerifyResult? last;
    final attempts = sdk.sdkSuccess ? 8 : 2;
    for (var i = 0; i < attempts; i++) {
      try {
        last = await _repo.verify(placed.orderNo);
        if (!last.isPending) break;
      } on ApiException catch (e) {
        last = PaymentVerifyResult(status: 'pending', message: e.message);
      }
      if (i < attempts - 1) await Future.delayed(const Duration(milliseconds: 2500));
    }
    _setBusy(false);

    final r = last ?? const PaymentVerifyResult(status: 'pending', message: 'Waiting for confirmation');
    if (r.isPaid) {
      _pendingPayment = null;
      return OrderOutcome(
        OrderOutcomeType.paid,
        orderNo: placed.orderNo,
        amount: placed.amount,
        method: PayMethod.online,
        deliveryBy: summary?.deliveryBy,
        message: 'Payment successful',
      );
    }
    if (r.isPending && sdk.sdkSuccess) {
      return OrderOutcome(
        OrderOutcomeType.pending,
        orderNo: placed.orderNo,
        amount: placed.amount,
        message: r.message.isNotEmpty
            ? r.message
            : 'We are confirming your payment. Your order will appear in My Orders shortly.',
      );
    }
    if (r.status == 'expired') {
      _pendingPayment = null;
      _idemKey = _newKey();
    }
    return OrderOutcome(
      OrderOutcomeType.failed,
      orderNo: placed.orderNo,
      amount: placed.amount,
      message: sdk.userCancelled
          ? 'Payment was cancelled. No money has been deducted.'
          : (r.message.isNotEmpty ? r.message : 'Payment failed. If money was deducted it will be refunded automatically.'),
    );
  }
}
