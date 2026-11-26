import 'package:exotic/core/api/api_client.dart';

/// What is being checked out: the cart (all / some rows) or a single "Buy now" item.
class CheckoutRequest {
  final String source; // cart | buy_now
  final List<int> cartIds;
  final int productId;
  final int variantId;
  final int quantity;

  const CheckoutRequest.cart({this.cartIds = const []})
      : source = 'cart',
        productId = 0,
        variantId = 0,
        quantity = 0;

  const CheckoutRequest.buyNow({
    required this.productId,
    this.variantId = 0,
    this.quantity = 1,
  })  : source = 'buy_now',
        cartIds = const [];

  bool get isBuyNow => source == 'buy_now';

  CheckoutRequest withQuantity(int q) => isBuyNow
      ? CheckoutRequest.buyNow(productId: productId, variantId: variantId, quantity: q)
      : this;

  Map<String, dynamic> toJson() => {
        'source': source,
        if (!isBuyNow && cartIds.isNotEmpty) 'cart_ids': cartIds,
        if (isBuyNow) ...{
          'product_id': productId,
          'variant_id': variantId,
          'quantity': quantity,
        },
      };
}

class CheckoutAddress {
  final int id;
  final String name;
  final String phone;
  final String line;
  final String city;
  final String state;
  final String pincode;
  final String badge;
  final bool isDefault;

  const CheckoutAddress({
    required this.id,
    required this.name,
    required this.phone,
    required this.line,
    required this.city,
    required this.state,
    required this.pincode,
    required this.badge,
    required this.isDefault,
  });

  String get full => [line, city, if (state.isNotEmpty) '$state - $pincode'].where((e) => e.trim().isNotEmpty).join(', ');

  factory CheckoutAddress.fromJson(Map<String, dynamic> j) => CheckoutAddress(
        id: asInt(j['ca_id']),
        name: asString(j['name']),
        phone: asString(j['phone']),
        line: asString(j['line']),
        city: asString(j['city']),
        state: asString(j['state']),
        pincode: asString(j['pincode']),
        badge: asString(j['badge'], 'Home'),
        isDefault: asBool(j['is_default']),
      );
}

class CheckoutItem {
  final int cartId;
  final int productId;
  final int variantId;
  final String name;
  final String? variantName;
  final String? image;
  final int quantity;
  final double mrp;
  final double price;
  final double lineMrp;
  final double lineTotal;
  final int discountPercent;
  final bool available;
  final String? unavailableReason;
  final bool deliverable;
  final double deliveryCharge;
  final bool freeShipping;
  final String? deliveryBy;
  final String sellerName;
  final bool returnable;

  const CheckoutItem({
    required this.cartId,
    required this.productId,
    required this.variantId,
    required this.name,
    this.variantName,
    this.image,
    required this.quantity,
    required this.mrp,
    required this.price,
    required this.lineMrp,
    required this.lineTotal,
    required this.discountPercent,
    required this.available,
    this.unavailableReason,
    required this.deliverable,
    required this.deliveryCharge,
    required this.freeShipping,
    this.deliveryBy,
    required this.sellerName,
    required this.returnable,
  });

  bool get ok => available && deliverable;

  factory CheckoutItem.fromJson(Map<String, dynamic> j) => CheckoutItem(
        cartId: asInt(j['cart_id']),
        productId: asInt(j['product_id']),
        variantId: asInt(j['variant_id']),
        name: asString(j['name']),
        variantName: (j['variant_name'] as String?)?.trim().isEmpty == true ? null : j['variant_name'] as String?,
        image: j['image'] as String?,
        quantity: asInt(j['quantity'], 1),
        mrp: asDouble(j['mrp']),
        price: asDouble(j['price']),
        lineMrp: asDouble(j['line_mrp']),
        lineTotal: asDouble(j['line_total']),
        discountPercent: asInt(j['discount_percent']),
        available: asBool(j['available']),
        unavailableReason: j['unavailable_reason'] as String?,
        deliverable: j['deliverable'] == null ? true : asBool(j['deliverable']),
        deliveryCharge: asDouble(j['delivery_charge']),
        freeShipping: asBool(j['free_shipping']),
        deliveryBy: j['delivery_by'] as String?,
        sellerName: asString(j['seller_name']),
        returnable: asBool(j['returnable']),
      );
}

class PriceSummary {
  final double totalMrp;
  final double discount;
  final double sellingTotal;
  final double delivery;
  final double platformFee;
  final double total;

  const PriceSummary({
    required this.totalMrp,
    required this.discount,
    required this.sellingTotal,
    required this.delivery,
    required this.platformFee,
    required this.total,
  });

  factory PriceSummary.fromJson(Map<String, dynamic> j) => PriceSummary(
        totalMrp: asDouble(j['total_mrp']),
        discount: asDouble(j['discount']),
        sellingTotal: asDouble(j['selling_total']),
        delivery: asDouble(j['delivery']),
        platformFee: asDouble(j['platform_fee']),
        total: asDouble(j['total']),
      );
}

class PaymentOption {
  final bool available;
  final String? reason;
  final double total;
  final double delivery;
  const PaymentOption({required this.available, this.reason, required this.total, required this.delivery});

  factory PaymentOption.fromJson(Map<String, dynamic>? j) => PaymentOption(
        available: asBool(j?['available']),
        reason: j?['reason'] as String?,
        total: asDouble(j?['total']),
        delivery: asDouble(j?['delivery']),
      );
}

class CheckoutSummary {
  final String source;
  final CheckoutAddress? address;
  final List<CheckoutItem> items;
  final int itemCount;
  final PriceSummary price;
  final PaymentOption online;
  final PaymentOption cod;
  final String? deliveryBy;
  final bool canPlaceOrder;
  final List<String> blockers;

  /// Number of units (Flipkart counts quantity, not lines).
  int get totalQuantity => items.where((i) => i.available).fold(0, (s, i) => s + i.quantity);

  const CheckoutSummary({
    required this.source,
    required this.address,
    required this.items,
    required this.itemCount,
    required this.price,
    required this.online,
    required this.cod,
    required this.deliveryBy,
    required this.canPlaceOrder,
    required this.blockers,
  });

  factory CheckoutSummary.fromJson(Map<String, dynamic> j) {
    final opts = (j['payment_options'] as Map?)?.cast<String, dynamic>() ?? {};
    return CheckoutSummary(
      source: asString(j['source'], 'cart'),
      address: j['address'] is Map ? CheckoutAddress.fromJson((j['address'] as Map).cast<String, dynamic>()) : null,
      items: ((j['items'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => CheckoutItem.fromJson(e.cast<String, dynamic>()))
          .toList(),
      itemCount: asInt(j['item_count']),
      price: PriceSummary.fromJson((j['price'] as Map?)?.cast<String, dynamic>() ?? {}),
      online: PaymentOption.fromJson((opts['online'] as Map?)?.cast<String, dynamic>()),
      cod: PaymentOption.fromJson((opts['cod'] as Map?)?.cast<String, dynamic>()),
      deliveryBy: j['delivery_by'] as String?,
      canPlaceOrder: asBool(j['can_place_order']),
      blockers: ((j['blockers'] as List?) ?? []).map((e) => e.toString()).toList(),
    );
  }
}

enum PayMethod { online, cod }

/// Result of POST orders/place.php
class PlaceOrderResult {
  final String orderNo;
  final int? orderId;
  final PayMethod method;
  final String status; // placed | payment_pending
  final String? paymentSessionId;
  final String environment;
  final double amount;
  final String? deliveryBy;

  const PlaceOrderResult({
    required this.orderNo,
    this.orderId,
    required this.method,
    required this.status,
    this.paymentSessionId,
    required this.environment,
    required this.amount,
    this.deliveryBy,
  });

  factory PlaceOrderResult.fromJson(Map<String, dynamic> j) => PlaceOrderResult(
        orderNo: asString(j['order_no']),
        orderId: j['order_id'] == null ? null : asInt(j['order_id']),
        method: j['payment_method'] == 'cod' ? PayMethod.cod : PayMethod.online,
        status: asString(j['status']),
        paymentSessionId: j['payment_session_id'] as String?,
        environment: asString(j['environment'], 'SANDBOX'),
        amount: asDouble(j['amount']),
        deliveryBy: j['delivery_by'] as String?,
      );
}

/// Result of POST payments/verify.php
class PaymentVerifyResult {
  final String status; // paid | pending | failed | expired
  final String message;
  final int? orderId;
  final String? paymentSessionId;

  const PaymentVerifyResult({required this.status, required this.message, this.orderId, this.paymentSessionId});

  bool get isPaid => status == 'paid';
  bool get isPending => status == 'pending';
}
