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
  /// Seller offers (Partner → Growth → Offers) when paying online / with COD.
  final double offerDiscount;
  final double offerDiscountCod;
  /// Xotic coupon discount.
  final double couponDiscount;
  final String? couponCode;
  /// Seller code (coupon / gift card) applied and what it saves (part of offerDiscount).
  final String? sellerCode;
  final double sellerCodeSaving;

  const PriceSummary({
    required this.totalMrp,
    required this.discount,
    required this.sellingTotal,
    required this.delivery,
    required this.platformFee,
    required this.total,
    this.offerDiscount = 0,
    this.offerDiscountCod = 0,
    this.couponDiscount = 0,
    this.couponCode,
    this.sellerCode,
    this.sellerCodeSaving = 0,
  });

  factory PriceSummary.fromJson(Map<String, dynamic> j) => PriceSummary(
        totalMrp: asDouble(j['total_mrp']),
        discount: asDouble(j['discount']),
        sellingTotal: asDouble(j['selling_total']),
        delivery: asDouble(j['delivery']),
        platformFee: asDouble(j['platform_fee']),
        total: asDouble(j['total']),
        offerDiscount: asDouble(j['offer_discount']),
        offerDiscountCod: asDouble(j['offer_discount_cod'] ?? j['offer_discount']),
        couponDiscount: asDouble(j['coupon_discount']),
        couponCode: j['coupon'] is Map ? (j['coupon'] as Map)['code']?.toString() : null,
        sellerCode: j['seller_code']?.toString(),
        sellerCodeSaving: asDouble(j['seller_code_saving']),
      );

  /// Rows for the price details: automatic seller offers, then the code (seller or Xotic).
  List<MapEntry<String, double>> discountRows({required bool cod}) {
    final offers = cod ? offerDiscountCod : offerDiscount;
    final codeSaving = sellerCode != null ? sellerCodeSaving : 0.0;
    return [
      MapEntry('Seller Offers', (offers - codeSaving).clamp(0, double.infinity).toDouble()),
      if (sellerCode != null) MapEntry('Seller Code ($sellerCode)', codeSaving),
      if (couponCode != null) MapEntry('Coupon ($couponCode)', couponDiscount),
    ];
  }
}

class PaymentOption {
  final bool available;
  final String? reason;
  final double total;
  final double delivery;
  final double offerDiscount;
  /// Prepaid-only seller offers the customer gives up with Cash on Delivery.
  final double prepaidOfferLost;
  const PaymentOption({
    required this.available,
    this.reason,
    required this.total,
    required this.delivery,
    this.offerDiscount = 0,
    this.prepaidOfferLost = 0,
  });

  factory PaymentOption.fromJson(Map<String, dynamic>? j) => PaymentOption(
        available: asBool(j?['available']),
        reason: j?['reason'] as String?,
        total: asDouble(j?['total']),
        delivery: asDouble(j?['delivery']),
        offerDiscount: asDouble(j?['offer_discount']),
        prepaidOfferLost: asDouble(j?['prepaid_offer_lost']),
      );
}

/// What happened to the coupon / seller code the customer typed.
class CouponResult {
  final String code;
  final bool applied;
  final String kind; // seller | xotic
  final double discount;
  final String message;
  const CouponResult({required this.code, required this.applied, required this.kind, required this.discount, required this.message});

  factory CouponResult.fromJson(Map<String, dynamic> j) => CouponResult(
        code: asString(j['code']),
        applied: asBool(j['applied']),
        kind: asString(j['kind'], 'xotic'),
        discount: asDouble(j['discount']),
        message: asString(j['message']),
      );
}

class OfferProduct {
  final int id;
  final String name;
  final String? image;
  final bool inCart;
  final bool applied;
  const OfferProduct({required this.id, required this.name, this.image, required this.inCart, required this.applied});

  factory OfferProduct.fromJson(Map<String, dynamic> j) => OfferProduct(
        id: asInt(j['id']),
        name: asString(j['name']),
        image: j['image'] as String?,
        inCart: asBool(j['in_cart']),
        applied: asBool(j['applied']),
      );
}

/// A seller offer card (same data the website payment page shows).
class OfferCard {
  final int id;
  final String type;
  final String typeName;
  final String title;
  final String description;
  final String benefit;
  final String seller;
  final double saving;    // paying online
  final double savingCod; // with Cash on Delivery
  final String hint;      // what is missing (offers not applied)
  final String state;     // applied | locked | better
  final List<OfferProduct> products;

  const OfferCard({
    required this.id,
    required this.type,
    required this.typeName,
    required this.title,
    required this.description,
    required this.benefit,
    required this.seller,
    required this.saving,
    required this.savingCod,
    required this.hint,
    required this.state,
    required this.products,
  });

  bool get applied => state == 'applied';

  factory OfferCard.fromJson(Map<String, dynamic> j, {required bool applied}) => OfferCard(
        id: asInt(j['id']),
        type: asString(j['type']),
        typeName: asString(j['type_name']),
        title: asString(j['title']),
        description: asString(j['description']),
        benefit: asString(j['benefit']),
        seller: asString(j['seller']),
        saving: asDouble(j['saving']),
        savingCod: asDouble(j['saving_cod']),
        hint: asString(j['hint']),
        state: applied ? 'applied' : asString(j['state'], 'locked'),
        products: ((j['products'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => OfferProduct.fromJson(e.cast<String, dynamic>()))
            .toList(),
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
  final CouponResult? coupon;
  final List<OfferCard> offersApplied;
  final List<OfferCard> offersAvailable;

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
    this.coupon,
    this.offersApplied = const [],
    this.offersAvailable = const [],
  });

  factory CheckoutSummary.fromJson(Map<String, dynamic> j) {
    final opts = (j['payment_options'] as Map?)?.cast<String, dynamic>() ?? {};
    final offers = (j['offers'] as Map?)?.cast<String, dynamic>() ?? {};
    List<OfferCard> cards(String k, bool applied) => ((offers[k] as List?) ?? [])
        .whereType<Map>()
        .map((e) => OfferCard.fromJson(e.cast<String, dynamic>(), applied: applied))
        .toList();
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
      coupon: j['coupon'] is Map ? CouponResult.fromJson((j['coupon'] as Map).cast<String, dynamic>()) : null,
      offersApplied: cards('applied', true),
      offersAvailable: cards('available', false),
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
