import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// Xotic UI kit — small, consistent building blocks used by checkout, payment
/// and orders. Colours are the app's existing theme colours (unchanged).
/// ─────────────────────────────────────────────────────────────────────────────
class XColors {
  XColors._();
  static const primary = Color(0xFF7C3AED); // brandPrimary
  static const secondary = Color(0xFF9747FF); // brandSecondary
  static const pink = Color(0xFFE94A75); // brandPink
  static const primarySoft = Color(0xFFF3EBFF);
  static const success = Color(0xFF16A34A);
  static const successSoft = Color(0xFFE8F5E9);
  static const danger = Color(0xFFDC2626);
  static const dangerSoft = Color(0xFFFDECEC);
  static const warning = Color(0xFFFF7043);
  static const warningSoft = Color(0xFFFFF3E0);
  static const text = Color(0xFF111827);
  static const textBody = Color(0xFF374151);
  static const muted = Color(0xFF6B7280);
  static const faint = Color(0xFF9CA3AF);
  static const border = Color(0xFFE5E7EB);
  static const divider = Color(0xFFF3F4F6);
  static const bg = Color(0xFFF1F3F6);
  static const surface = Colors.white;
}

class XSpace {
  XSpace._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

/// Indian-format currency: ₹1,23,456 (paise only when present).
String inr(num value) {
  final hasPaise = (value - value.truncate()).abs() > 0.009;
  final f = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: hasPaise ? 2 : 0,
  );
  return f.format(value);
}

/// White card section with optional title + trailing action.
class XSection extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  const XSection({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(XSpace.lg),
    this.margin = const EdgeInsets.only(bottom: XSpace.sm),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      color: XColors.surface,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    title!,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: XColors.text,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: XSpace.md),
          ],
          child,
        ],
      ),
    );
  }
}

/// Full-width primary action with built-in loading state.
class XPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color color;
  final double height;

  const XPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.color = XColors.primary,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: loading || onPressed == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onPressed!();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: loading ? color : const Color(0xFFD1D5DB),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: XSpace.xl),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: loading
              ? const SizedBox(
                  key: ValueKey('l'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : Row(
                  key: const ValueKey('t'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18),
                      const SizedBox(width: XSpace.sm),
                    ],
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Sticky bottom bar: amount on the left, CTA on the right (Flipkart style).
class XPriceActionBar extends StatelessWidget {
  final double amount;
  final double? strikeAmount;
  final String actionLabel;
  final VoidCallback? onAction;
  final bool loading;
  final VoidCallback? onTapDetails;

  const XPriceActionBar({
    super.key,
    required this.amount,
    this.strikeAmount,
    required this.actionLabel,
    required this.onAction,
    this.loading = false,
    this.onTapDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.md, XSpace.lg, XSpace.md),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onTapDetails,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (strikeAmount != null && strikeAmount! > amount)
                        Text(
                          inr(strikeAmount!),
                          style: const TextStyle(
                            fontSize: 12,
                            color: XColors.faint,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      Text(
                        inr(amount),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: XColors.text,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (onTapDetails != null)
                        const Text(
                          'View price details',
                          style: TextStyle(
                            fontSize: 12,
                            color: XColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: XSpace.md),
              SizedBox(
                width: 170,
                child: XPrimaryButton(
                  label: actionLabel,
                  onPressed: onAction,
                  loading: loading,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple 3-step progress header: Address · Order Summary · Payment.
class XCheckoutSteps extends StatelessWidget {
  final int current; // 0..2
  const XCheckoutSteps({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    const labels = ['Address', 'Order Summary', 'Payment'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(XSpace.xl, XSpace.md, XSpace.xl, XSpace.md),
      child: Row(
        children: List.generate(labels.length * 2 - 1, (i) {
          if (i.isOdd) {
            final done = (i ~/ 2) < current;
            return Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: done ? XColors.primary : XColors.border,
              ),
            );
          }
          final idx = i ~/ 2;
          final done = idx < current;
          final active = idx == current;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done || active ? XColors.primary : Colors.white,
                  border: Border.all(
                    color: done || active ? XColors.primary : XColors.border,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: done
                    ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                    : Text(
                        '${idx + 1}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : XColors.muted,
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                labels[idx],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? XColors.text : XColors.muted,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// Price details table used on summary, payment and order detail.
class XPriceDetails extends StatelessWidget {
  final int itemCount;
  final double totalMrp;
  final double discount;
  final double delivery;
  final double platformFee;
  final double total;
  final String totalLabel;
  final List<MapEntry<String, double>> extraRows;
  /// Extra discounts shown in green as "− ₹…" (seller offers, coupon) — counted in "You will save".
  final List<MapEntry<String, double>> discountRows;
  final bool showDelivery;

  const XPriceDetails({
    super.key,
    required this.itemCount,
    required this.totalMrp,
    required this.discount,
    required this.delivery,
    this.platformFee = 0,
    required this.total,
    this.totalLabel = 'Total Amount',
    this.extraRows = const [],
    this.discountRows = const [],
    this.showDelivery = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget row(String l, String v, {Color? color, bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l,
                  style: TextStyle(
                    fontSize: bold ? 15 : 14,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: XColors.textBody,
                  ),
                ),
              ),
              Text(
                v,
                style: TextStyle(
                  fontSize: bold ? 15 : 14,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: color ?? XColors.text,
                ),
              ),
            ],
          ),
        );

    final saved = discount + discountRows.fold<double>(0, (s, e) => s + (e.value > 0 ? e.value : 0));
    return Column(
      children: [
        row('Price ($itemCount item${itemCount == 1 ? '' : 's'})', inr(totalMrp)),
        if (discount > 0) row('Discount', '− ${inr(discount)}', color: XColors.success),
        for (final e in discountRows)
          if (e.value > 0) row(e.key, '− ${inr(e.value)}', color: XColors.success),
        if (showDelivery)
          row('Delivery Charges', delivery <= 0 ? 'FREE' : inr(delivery),
              color: delivery <= 0 ? XColors.success : null),
        if (platformFee > 0) row('Platform Fee', inr(platformFee)),
        for (final e in extraRows) row(e.key, inr(e.value)),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: XDashedDivider(),
        ),
        row(totalLabel, inr(total), bold: true),
        if (saved > 0) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: XDashedDivider(),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: XSpace.md, vertical: 10),
            decoration: BoxDecoration(
              color: XColors.successSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'You will save ${inr(saved)} on this order',
              style: const TextStyle(
                color: XColors.success,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class XDashedDivider extends StatelessWidget {
  const XDashedDivider({super.key});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final count = (c.maxWidth / 7).floor();
        return Row(
          children: List.generate(
            count,
            (_) => Expanded(
              child: Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                color: XColors.border,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Product thumbnail with graceful placeholder.
class XThumb extends StatelessWidget {
  final String? url;
  final double size;
  const XThumb({super.key, required this.url, this.size = 72});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: const Color(0xFFF5F5FA),
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: XColors.faint, size: size * 0.38),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(color: XColors.divider),
          borderRadius: BorderRadius.circular(8),
        ),
        child: (url == null || url!.isEmpty)
            ? placeholder
            : Image.network(
                url!,
                width: size,
                height: size,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => placeholder,
                loadingBuilder: (c, child, p) => p == null ? child : placeholder,
              ),
      ),
    );
  }
}

/// Full-screen error with retry.
class XErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final IconData icon;
  const XErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.icon = Icons.wifi_off_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: XColors.primarySoft, shape: BoxShape.circle),
              child: Icon(icon, color: XColors.primary, size: 34),
            ),
            const SizedBox(height: XSpace.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: XColors.textBody, height: 1.4),
            ),
            const SizedBox(height: XSpace.xl),
            SizedBox(
              width: 160,
              child: OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  foregroundColor: XColors.primary,
                  side: const BorderSide(color: XColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Try again', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Friendly empty state.
class XEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const XEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(color: XColors.primarySoft, shape: BoxShape.circle),
              child: Icon(icon, color: XColors.primary, size: 40),
            ),
            const SizedBox(height: XSpace.xl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: XColors.text),
            ),
            const SizedBox(height: XSpace.sm),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: XColors.muted, height: 1.45),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: XSpace.xl),
              SizedBox(width: 200, child: XPrimaryButton(label: actionLabel!, onPressed: onAction)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shimmer placeholder block.
class XSkeleton extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;
  const XSkeleton({super.key, required this.height, this.width, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFEDEEF2),
      highlightColor: const Color(0xFFF8F8FB),
      child: Container(
        height: height,
        width: width ?? double.infinity,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius)),
      ),
    );
  }
}

/// Standard light app bar used by the new screens.
PreferredSizeWidget xAppBar(
  BuildContext context, {
  required String title,
  String? subtitle,
  List<Widget>? actions,
  VoidCallback? onBack,
}) {
  return AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
    foregroundColor: XColors.text,
    elevation: 0,
    scrolledUnderElevation: 0.5,
    shadowColor: Colors.black26,
    titleSpacing: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: onBack ?? () => Navigator.of(context).maybePop(),
    ),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: XColors.text),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: XColors.muted, fontWeight: FontWeight.w500),
          ),
      ],
    ),
    actions: actions,
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(1),
      child: Divider(height: 1, thickness: 1, color: XColors.divider),
    ),
  );
}

void xToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: error ? XColors.danger : XColors.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.w500)),
        duration: const Duration(seconds: 3),
      ),
    );
}

/// Tag like "20% off" / "FREE delivery".
class XTag extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;
  const XTag(this.text, {super.key, this.color = XColors.success, this.bg = XColors.successSoft});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

/// Version-independent radio indicator (no RadioGroup API needed).
class XRadio extends StatelessWidget {
  final bool selected;
  final bool enabled;
  const XRadio({super.key, required this.selected, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final c = !enabled ? XColors.border : (selected ? XColors.primary : XColors.faint);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: c, width: selected ? 6 : 1.6),
      ),
    );
  }
}
