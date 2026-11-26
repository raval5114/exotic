import 'package:exotic/data/models/cart.dart';
import 'package:flutter/material.dart';

/// CartProvider is the single source of truth for cart data in the app.
///
/// All totals are *derived* from the items (unit MRP × qty, selling price × qty)
/// so they always stay correct after quantity changes / removals.
/// Delivery charges are calculated by the server at checkout.
class CartProvider extends ChangeNotifier {
  List<Cart> _cartProducts = [];
  int _platformFee = 0;
  int? _platformFeePerItem;

  bool isLoading = true;
  bool hasData = false;

  List<Cart> get cartProducts => List.unmodifiable(_cartProducts);

  int get itemCount => _cartProducts.length;

  int get totalQuantity => _cartProducts.fold(0, (s, e) => s + e.quantity);

  /// Total MRP of all items (unit MRP × quantity).
  int get totalMrp => _cartProducts.fold(0, (s, e) => s + e.mrp * e.quantity);

  /// Sum of selling prices.
  double get sellingTotal => _cartProducts.fold(0.0, (s, e) => s + e.finalPrice * e.quantity);

  /// Discount amount (MRP − selling price).
  double get totalDiscount => (totalMrp - sellingTotal).clamp(0, double.infinity).toDouble();

  int get platformFee => _platformFeePerItem == null ? _platformFee : _platformFeePerItem! * _cartProducts.length;

  /// Payable before delivery charges.
  double get grandTotal => sellingTotal + platformFee;

  /// Discount % of a single cart line (works for flat and % discounts).
  static int discountPercent(Cart c) =>
      c.mrp > 0 && c.finalPrice < c.mrp ? (((c.mrp - c.finalPrice) / c.mrp) * 100).round() : 0;

  void updateFromApi({
    required List<Cart> products,
    required int totalMrp,
    required double totalDiscount,
    required int platformFee,
    required double grandTotal,
  }) {
    _cartProducts = List.of(products);
    _platformFee = platformFee;
    _platformFeePerItem = products.isEmpty ? null : (platformFee ~/ products.length);
    isLoading = false;
    hasData = products.isNotEmpty;
    notifyListeners();
  }

  void removeCart(int cartId) {
    final before = _cartProducts.length;
    _cartProducts.removeWhere((e) => e.cartId == cartId);
    if (_cartProducts.length == before) return;
    hasData = _cartProducts.isNotEmpty;
    notifyListeners();
  }

  void addQuantity(int cartId) => _changeQty(cartId, 1);

  void minusQuantity(int cartId) => _changeQty(cartId, -1);

  void _changeQty(int cartId, int delta) {
    final index = _cartProducts.indexWhere((e) => e.cartId == cartId);
    if (index == -1) return;
    final item = _cartProducts[index];
    final q = (item.quantity + delta).clamp(1, 10);
    if (q == item.quantity) return;
    _cartProducts[index] = item.copyWith(quantity: q, totalPrice: item.finalPrice * q);
    notifyListeners();
  }

  void clearCart() {
    _cartProducts.clear();
    _platformFee = 0;
    _platformFeePerItem = null;
    hasData = false;
    isLoading = false;
    notifyListeners();
  }
}
