import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/features/checkout/checkout_models.dart';

class CheckoutRepository {
  final ApiClient _api;
  CheckoutRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  Future<CheckoutSummary> summary(CheckoutRequest req, {int? addressId, String? couponCode}) async {
    final res = await _api.post('checkout/summary.php', body: {
      ...req.toJson(),
      if (addressId != null && addressId > 0) 'address_id': addressId,
      if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
    });
    return CheckoutSummary.fromJson((res['data'] as Map).cast<String, dynamic>());
  }

  Future<PlaceOrderResult> place({
    required CheckoutRequest req,
    required int addressId,
    required PayMethod method,
    required double expectedTotal,
    required String idempotencyKey,
    String? couponCode,
  }) async {
    final res = await _api.post('orders/place.php', body: {
      ...req.toJson(),
      if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
      'address_id': addressId,
      'payment_method': method == PayMethod.cod ? 'cod' : 'online',
      'expected_total': expectedTotal,
      'idempotency_key': idempotencyKey,
    });
    return PlaceOrderResult.fromJson((res['data'] as Map).cast<String, dynamic>());
  }

  Future<PaymentVerifyResult> verify(String orderNo) async {
    final res = await _api.post('payments/verify.php', body: {'order_no': orderNo});
    final d = (res['data'] as Map).cast<String, dynamic>();
    return PaymentVerifyResult(
      status: asString(d['status'], 'pending'),
      message: asString(res['message']),
      orderId: d['order_id'] == null ? null : asInt(d['order_id']),
      paymentSessionId: d['payment_session_id'] as String?,
    );
  }
}
