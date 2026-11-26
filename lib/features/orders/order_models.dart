import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/features/checkout/checkout_models.dart';

class OrderStep {
  final String key;
  final String label;
  final bool done;
  final String? date;
  const OrderStep({required this.key, required this.label, required this.done, this.date});

  factory OrderStep.fromJson(Map<String, dynamic> j) => OrderStep(
        key: asString(j['key']),
        label: asString(j['label']),
        done: asBool(j['done']),
        date: j['date'] as String?,
      );
}

class OrderItem {
  final int voPk;
  final String subOrderNo;
  final int orderItemId;
  final int productId;
  final String name;
  final String? image;
  final int quantity;
  final double mrp;
  final double total;
  final double shipping;
  final String sellerName;
  final String status; // ordered|confirmed|packed|shipped|delivered|cancelled|returned|replacement
  final String statusLabel;
  final String statusText;
  final int stage;
  final List<OrderStep> steps;
  final String? trackingUrl;
  final String? awb;
  final String? courier;
  final bool canCancel;
  final bool canReturn;
  final String? returnTill;
  final String? returnStatus;
  final String? returnType;
  final bool replaceable;

  const OrderItem({
    required this.voPk,
    required this.subOrderNo,
    required this.orderItemId,
    required this.productId,
    required this.name,
    this.image,
    required this.quantity,
    required this.mrp,
    required this.total,
    required this.shipping,
    required this.sellerName,
    required this.status,
    required this.statusLabel,
    required this.statusText,
    required this.stage,
    required this.steps,
    this.trackingUrl,
    this.awb,
    this.courier,
    required this.canCancel,
    required this.canReturn,
    this.returnTill,
    this.returnStatus,
    this.returnType,
    required this.replaceable,
  });

  bool get isCancelled => status == 'cancelled';
  bool get isDelivered => status == 'delivered';

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        voPk: asInt(j['vo_pk']),
        subOrderNo: asString(j['sub_order_no']),
        orderItemId: asInt(j['order_item_id']),
        productId: asInt(j['product_id']),
        name: asString(j['name']),
        image: j['image'] as String?,
        quantity: asInt(j['quantity'], 1),
        mrp: asDouble(j['mrp']),
        total: asDouble(j['total']),
        shipping: asDouble(j['shipping']),
        sellerName: asString(j['seller_name']),
        status: asString(j['status'], 'ordered'),
        statusLabel: asString(j['status_label']),
        statusText: asString(j['status_text']),
        stage: asInt(j['stage']),
        steps: ((j['steps'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => OrderStep.fromJson(e.cast<String, dynamic>()))
            .toList(),
        trackingUrl: j['tracking_url'] as String?,
        awb: j['awb'] as String?,
        courier: j['courier'] as String?,
        canCancel: asBool(j['can_cancel']),
        canReturn: asBool(j['can_return']),
        returnTill: j['return_till'] as String?,
        returnStatus: j['return_status'] as String?,
        returnType: j['return_type'] as String?,
        replaceable: asBool(j['replaceable']),
      );
}

class OrderPayment {
  final String mode; // online | cod
  final String label;
  final String status;
  final String statusLabel;
  const OrderPayment({required this.mode, required this.label, required this.status, required this.statusLabel});

  factory OrderPayment.fromJson(Map<String, dynamic>? j) => OrderPayment(
        mode: asString(j?['mode'], 'online'),
        label: asString(j?['label']),
        status: asString(j?['status']),
        statusLabel: asString(j?['status_label']),
      );
}

class OrderPrice {
  final double totalMrp;
  final double discount;
  final double delivery;
  final double platformFee;
  final double total;
  final double cancelledAmount;
  const OrderPrice({
    required this.totalMrp,
    required this.discount,
    required this.delivery,
    required this.platformFee,
    required this.total,
    required this.cancelledAmount,
  });

  factory OrderPrice.fromJson(Map<String, dynamic>? j) => OrderPrice(
        totalMrp: asDouble(j?['total_mrp']),
        discount: asDouble(j?['discount']),
        delivery: asDouble(j?['delivery']),
        platformFee: asDouble(j?['platform_fee']),
        total: asDouble(j?['total']),
        cancelledAmount: asDouble(j?['cancelled_amount']),
      );
}

class Order {
  final int orderId;
  final String orderNo;
  final String? placedAt;
  final String status;
  final String statusLabel;
  final double total;
  final OrderPayment payment;
  final List<OrderItem> items;
  // detail-only
  final CheckoutAddress? address;
  final OrderPrice? price;

  const Order({
    required this.orderId,
    required this.orderNo,
    this.placedAt,
    required this.status,
    required this.statusLabel,
    required this.total,
    required this.payment,
    required this.items,
    this.address,
    this.price,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        orderId: asInt(j['order_id']),
        orderNo: asString(j['order_no']),
        placedAt: j['placed_at'] as String?,
        status: asString(j['status']),
        statusLabel: asString(j['status_label']),
        total: asDouble(j['total']),
        payment: OrderPayment.fromJson((j['payment'] as Map?)?.cast<String, dynamic>()),
        items: ((j['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => OrderItem.fromJson(e.cast<String, dynamic>()))
            .toList(),
        address: j['address'] is Map ? CheckoutAddress.fromJson((j['address'] as Map).cast<String, dynamic>()) : null,
        price: j['price'] is Map ? OrderPrice.fromJson((j['price'] as Map).cast<String, dynamic>()) : null,
      );
}

class OrdersPage {
  final List<Order> orders;
  final bool hasMore;
  final int total;
  const OrdersPage({required this.orders, required this.hasMore, required this.total});
}
