import 'package:exotic/data/models/product_orignal.dart';
import 'package:flutter/material.dart';

enum Policies {
  freeDelivery(Icons.local_shipping),
  easyReturns(Icons.assignment_return),
  securePayment(Icons.lock),
  customerSupport(Icons.support_agent);

  final IconData icon;

  const Policies(this.icon);
}

class ProductDeliveryAndReturnPolicyComponent extends StatelessWidget {
  final ProductModel product;
  const ProductDeliveryAndReturnPolicyComponent({
    super.key,
    required this.product,
  });

  Widget _buildPolicyTile({
    required IconData icon,
    required Widget title,
    Widget? subtitle,
  }) {
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 22, color: Colors.grey),
      title: title,
      subtitle: subtitle,
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
    );
  }

  List<Map<String, dynamic>> policies(ProductModel product) {
    final policies = <Map<String, dynamic>>[];
    final days = int.tryParse(product.pShippingDays ?? '');
    final eta = days != null && days > 0 && days < 30 ? 'Usually delivered in $days–${days + 2} days' : null;
    policies.add({
      "icon": Icons.local_shipping,
      "title": product.pFreeShipping == "1" ? "Free Delivery" : "Standard Delivery",
      if (eta != null) "subtitle": eta,
    });
    if (product.pReturn == "1" || product.pReplace == "1") {
      policies.add({
        "icon": Icons.assignment_return,
        "title": product.pReturn == "1" ? "7 days easy return" : "7 days replacement",
      });
    } else {
      policies.add({"icon": Icons.block, "title": "Not returnable"});
    }
    if (product.pCashOnDelivery == "1") {
      policies.add({"icon": Icons.money, "title": "Cash on Delivery available"});
    }
    return policies;
  }

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> policiesMapped = policies(product);
    if (policiesMapped.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Delivery & Policies",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontFamily: 'Roboto',
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          ...policiesMapped.asMap().entries.map((entry) {
            final policy = entry.value;
            final isLast = entry.key == policiesMapped.length - 1;
            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        policy['icon'],
                        size: 20,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            policy['title'],
                            style: Theme.of(
                              context,
                            ).textTheme.titleSmall?.copyWith(
                              fontFamily: 'Roboto',
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (policy['subtitle'] != null &&
                              policy['subtitle'].toString().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              policy['subtitle'].toString(),
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(
                                fontFamily: 'Roboto',
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (!isLast)
                  const Divider(
                    thickness: 1,
                    height: 24,
                    color: Colors.black12,
                  ),
              ],
            );
          }).toList(),
        ],
      ),
    );
  }
}
