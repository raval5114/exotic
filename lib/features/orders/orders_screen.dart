import 'dart:async';

import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/features/orders/order_models.dart';
import 'package:exotic/features/orders/order_status_style.dart';
import 'package:exotic/features/orders/orders_repository.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// My Orders — searchable, filterable, paginated list (one card per item).
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _repo = OrdersRepository();
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  static const _filters = <(String, String)>[
    ('all', 'All'),
    ('active', 'In progress'),
    ('delivered', 'Delivered'),
    ('cancelled', 'Cancelled'),
    ('returned', 'Returned'),
  ];

  String _status = 'all';
  final List<Order> _orders = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _loadMore();
    });
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rid = ++_requestId;
    setState(() {
      _loading = _orders.isEmpty;
      _error = null;
    });
    try {
      final p = await _repo.list(page: 1, status: _status, query: _search.text);
      if (!mounted || rid != _requestId) return;
      setState(() {
        _orders
          ..clear()
          ..addAll(p.orders);
        _page = 1;
        _hasMore = p.hasMore;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || rid != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loading) return;
    setState(() => _loadingMore = true);
    final rid = _requestId;
    try {
      final p = await _repo.list(page: _page + 1, status: _status, query: _search.text);
      if (!mounted || rid != _requestId) return;
      setState(() {
        _orders.addAll(p.orders);
        _page += 1;
        _hasMore = p.hasMore;
      });
    } on ApiException catch (_) {
      // keep the list; user can scroll again
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _orders.clear();
      _load();
    });
  }

  void _setFilter(String s) {
    if (s == _status) return;
    setState(() {
      _status = s;
      _orders.clear();
    });
    _load();
  }

  Future<void> _open(Order o) async {
    final changed = await context.push<bool>('/order/${o.orderNo}');
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: XColors.bg,
      appBar: xAppBar(context, title: 'My Orders'),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.md, XSpace.lg, XSpace.sm),
            child: TextField(
              controller: _search,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search your orders',
                hintStyle: const TextStyle(color: XColors.faint, fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: XColors.muted),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: XColors.muted),
                        onPressed: () {
                          _search.clear();
                          _onSearch('');
                          setState(() {});
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: XColors.bg,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ),
          Container(
            color: Colors.white,
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: XSpace.lg, vertical: 8),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: XSpace.sm),
              itemBuilder: (_, i) {
                final (key, label) = _filters[i];
                final sel = key == _status;
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _setFilter(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? XColors.primarySoft : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sel ? XColors.primary : XColors.border),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        color: sel ? XColors.primary : XColors.textBody,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1, color: XColors.divider),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return ListView.builder(
        padding: const EdgeInsets.only(top: XSpace.sm),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          color: Colors.white,
          margin: const EdgeInsets.only(bottom: 1),
          padding: const EdgeInsets.all(XSpace.lg),
          child: const Row(
            children: [
              XSkeleton(height: 64, width: 64, radius: 8),
              SizedBox(width: XSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    XSkeleton(height: 14, width: 140),
                    SizedBox(height: 10),
                    XSkeleton(height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_error != null && _orders.isEmpty) {
      return XErrorView(message: _error!, onRetry: _load);
    }
    if (_orders.isEmpty) {
      final searching = _search.text.isNotEmpty || _status != 'all';
      return XEmptyView(
        icon: searching ? Icons.search_off_rounded : Icons.inventory_2_outlined,
        title: searching ? 'No matching orders' : 'No orders yet',
        subtitle: searching
            ? 'Try a different search or filter.'
            : 'Looks like you haven\'t placed an order yet. Start exploring great products!',
        actionLabel: searching ? null : 'Start shopping',
        onAction: searching ? null : () => context.go('/home'),
      );
    }

    final rows = <Widget>[];
    for (final o in _orders) {
      for (final it in o.items) {
        rows.add(_OrderItemCard(order: o, item: it, onTap: () => _open(o)));
      }
    }
    return RefreshIndicator(
      color: XColors.primary,
      onRefresh: _load,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: XSpace.sm, bottom: XSpace.xxl),
        children: [
          ...rows,
          if (_loadingMore)
            const Padding(
              padding: EdgeInsets.all(XSpace.lg),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: XColors.primary),
                ),
              ),
            ),
          if (!_hasMore && rows.length > 4)
            const Padding(
              padding: EdgeInsets.all(XSpace.lg),
              child: Center(child: Text('That\'s all your orders', style: TextStyle(color: XColors.faint, fontSize: 12))),
            ),
        ],
      ),
    );
  }
}

class _OrderItemCard extends StatelessWidget {
  final Order order;
  final OrderItem item;
  final VoidCallback onTap;
  const _OrderItemCard({required this.order, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final st = OrderStatusStyle.of(item.status);
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(XSpace.lg),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: XColors.divider))),
          child: Row(
            children: [
              XThumb(url: item.image, size: 64),
              const SizedBox(width: XSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 8, height: 8, decoration: BoxDecoration(color: st.color, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            item.statusText.isNotEmpty ? item.statusText : item.statusLabel,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: st.color),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: XColors.textBody, height: 1.3),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [if (order.placedAt != null) 'Ordered ${order.placedAt}', inr(item.total)].join('  ·  '),
                      style: const TextStyle(fontSize: 12, color: XColors.faint),
                    ),
                    if (item.returnStatus != null) ...[
                      const SizedBox(height: 6),
                      XTag(
                        '${item.returnType == 'replacement' ? 'Replacement' : 'Return'}: ${item.returnStatus}',
                        color: XColors.warning,
                        bg: XColors.warningSoft,
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: XColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}
