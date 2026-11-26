import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/features/orders/order_models.dart';

class OrdersRepository {
  final ApiClient _api;
  OrdersRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  Future<OrdersPage> list({int page = 1, String status = 'all', String query = ''}) async {
    final res = await _api.get('orders/list.php', query: {
      'page': page,
      'per_page': 10,
      'status': status,
      if (query.trim().isNotEmpty) 'q': query.trim(),
    });
    final d = (res['data'] as Map).cast<String, dynamic>();
    return OrdersPage(
      orders: ((d['orders'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Order.fromJson(e.cast<String, dynamic>()))
          .toList(),
      hasMore: asBool(d['has_more']),
      total: asInt(d['total']),
    );
  }

  Future<Order> detail(String orderNo) async {
    final res = await _api.get('orders/detail.php', query: {'order_no': orderNo});
    return Order.fromJson((res['data'] as Map).cast<String, dynamic>());
  }

  /// Returns the server message (e.g. refund info).
  Future<String> cancel({required int voPk, required String reason, String comment = ''}) async {
    final res = await _api.post('orders/cancel.php', body: {
      'vo_pk': voPk,
      'reason': reason,
      'comment': comment,
    });
    final d = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final refund = d['refund_message'] as String?;
    return refund ?? asString(res['message'], 'Item cancelled');
  }

  Future<String> requestReturn({
    required int orderItemId,
    required String type,
    required String reason,
    String comment = '',
  }) async {
    final res = await _api.post('orders/return.php', body: {
      'order_item_id': orderItemId,
      'type': type,
      'reason': reason,
      'comment': comment,
    });
    return asString(res['message'], 'Request submitted');
  }
}
