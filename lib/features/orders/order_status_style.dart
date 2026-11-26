import 'package:exotic/core/ui/xui.dart';
import 'package:flutter/material.dart';

/// Colour + icon for each customer-facing order status.
class OrderStatusStyle {
  final Color color;
  final Color bg;
  final IconData icon;
  const OrderStatusStyle(this.color, this.bg, this.icon);

  static OrderStatusStyle of(String status) {
    switch (status) {
      case 'delivered':
        return const OrderStatusStyle(XColors.success, XColors.successSoft, Icons.check_circle_rounded);
      case 'cancelled':
        return const OrderStatusStyle(XColors.danger, XColors.dangerSoft, Icons.cancel_rounded);
      case 'returned':
      case 'replacement':
        return const OrderStatusStyle(XColors.warning, XColors.warningSoft, Icons.assignment_return_rounded);
      case 'shipped':
        return const OrderStatusStyle(XColors.primary, XColors.primarySoft, Icons.local_shipping_rounded);
      case 'packed':
        return const OrderStatusStyle(XColors.primary, XColors.primarySoft, Icons.inventory_2_rounded);
      default:
        return const OrderStatusStyle(XColors.primary, XColors.primarySoft, Icons.schedule_rounded);
    }
  }
}
