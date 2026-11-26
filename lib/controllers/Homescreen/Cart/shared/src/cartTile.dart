import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/models/cart.dart';
import 'package:exotic/data/providers/cart_provider.dart';
import 'package:flutter/material.dart';

/// One cart line — clean, Flipkart-style card.
class CartTile extends StatelessWidget {
  final Cart item;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final VoidCallback onSaveForLater;
  final VoidCallback onBuyNow;
  final VoidCallback onAdd;
  final VoidCallback onMinus;

  const CartTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onRemove,
    required this.onSaveForLater,
    required this.onBuyNow,
    required this.onAdd,
    required this.onMinus,
  });

  @override
  Widget build(BuildContext context) {
    final off = CartProvider.discountPercent(item);
    final lineMrp = item.mrp * item.quantity;
    final lineTotal = item.finalPrice * item.quantity;

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: XSpace.sm),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(XSpace.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      XThumb(url: item.image, size: 84),
                      const SizedBox(height: XSpace.md),
                      _QtyBox(qty: item.quantity, onAdd: onAdd, onMinus: onMinus),
                    ],
                  ),
                  const SizedBox(width: XSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, color: XColors.text, height: 1.3),
                        ),
                        if ((item.variantName ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(item.variantName!, style: const TextStyle(fontSize: 12, color: XColors.muted)),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (off > 0)
                              Text('$off% off',
                                  style: const TextStyle(
                                      color: XColors.success, fontWeight: FontWeight.w700, fontSize: 13)),
                            if (lineMrp > lineTotal)
                              Text(inr(lineMrp),
                                  style: const TextStyle(
                                      color: XColors.faint, decoration: TextDecoration.lineThrough, fontSize: 13)),
                            Text(inr(lineTotal),
                                style: const TextStyle(
                                    color: XColors.text, fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (item.freeShipping == 1)
                          const Row(
                            children: [
                              Icon(Icons.local_shipping_outlined, size: 14, color: XColors.success),
                              SizedBox(width: 4),
                              Text('FREE Delivery',
                                  style: TextStyle(fontSize: 12, color: XColors.success, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        if (item.codAvailable != 1) ...[
                          const SizedBox(height: 4),
                          const Text('Prepaid only',
                              style: TextStyle(fontSize: 11, color: XColors.muted, fontWeight: FontWeight.w500)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: XColors.divider),
          IntrinsicHeight(
            child: Row(
              children: [
                _action(Icons.favorite_border_rounded, 'Save for later', onSaveForLater),
                const VerticalDivider(width: 1, color: XColors.divider),
                _action(Icons.delete_outline_rounded, 'Remove', onRemove),
                const VerticalDivider(width: 1, color: XColors.divider),
                _action(Icons.flash_on_rounded, 'Buy this now', onBuyNow),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: XColors.textBody),
              const SizedBox(width: 5),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: XColors.textBody, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyBox extends StatelessWidget {
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onMinus;
  const _QtyBox({required this.qty, required this.onAdd, required this.onMinus});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, VoidCallback? f) => InkWell(
          onTap: f,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(i, size: 16, color: f == null ? XColors.border : XColors.text),
          ),
        );
    return Container(
      decoration: BoxDecoration(border: Border.all(color: XColors.border), borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, qty > 1 ? onMinus : null),
          Container(
            width: 28,
            alignment: Alignment.center,
            child: Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ),
          btn(Icons.add_rounded, qty < 10 ? onAdd : null),
        ],
      ),
    );
  }
}
