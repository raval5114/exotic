import 'package:exotic/controllers/Homescreen/Homepage/Elements/banner_carosol.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_3d_icon_tray_component.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_budget_deals_component.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_category_grid.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_charm_slider.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_featured_slider.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_grid_offers.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_offer_strip.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/mobile_banner_widget.dart';
import 'package:exotic/controllers/Homescreen/Homepage/Elements/product_gallery.dart';
import 'package:exotic/data/models/Homepage/PageModel.dart';
import 'package:exotic/data/models/Homepage/elements/mobile-promo-banner.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_3d_icon_tray.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_budget_deals.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_category_strip.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_charm_slider.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_feature_slider.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_grid_offer.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_offer_strip.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_sponsored_banner.dart';
import 'package:exotic/data/models/Homepage/elements/mobile_suggestion_grid.dart';
import 'package:exotic/data/models/Homepage/elements/shell/Element.dart';
import 'package:exotic/core/env.dart';
import 'package:flutter/material.dart';

class RowPageComponent extends StatefulWidget {
  final String tabName;
  final Rows rows;
  const RowPageComponent({
    super.key,
    required this.rows,
    required this.tabName,
  });

  @override
  State<RowPageComponent> createState() => _RowPageComponentState();
}

class _RowPageComponentState extends State<RowPageComponent>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.08),
      end: Offset.zero,
    ).animate(_fadeAnimation);

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Admin colours may be "#fff", "#ffffff", "#80ffffff", "transparent" or empty.
  Color? _color(String raw) {
    var hex = raw.trim().replaceAll('#', '');
    if (hex.isEmpty) return null;
    if (hex.toLowerCase() == 'transparent') return Colors.transparent;
    if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
    if (hex.length == 6) hex = 'FF$hex';
    final v = int.tryParse(hex, radix: 16);
    return v == null ? null : Color(v);
  }

  /// CSS-like box values from the admin: "16", "16px", "8px 16px", "4 8 4 8".
  /// Returns null for empty / all-zero so the app's default spacing is kept.
  EdgeInsets? _box(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .map((e) => double.tryParse(e.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0)
        .toList();
    if (parts.isEmpty || parts.every((v) => v == 0)) return null;
    switch (parts.length) {
      case 1:
        return EdgeInsets.all(parts[0]);
      case 2:
        return EdgeInsets.symmetric(vertical: parts[0], horizontal: parts[1]);
      case 3:
        return EdgeInsets.fromLTRB(parts[1], parts[0], parts[1], parts[2]);
      default:
        return EdgeInsets.fromLTRB(parts[3], parts[0], parts[1], parts[2]);
    }
  }

  double _num(String raw) => double.tryParse(raw.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

  String? _imageUrl(String raw) {
    final v = raw.trim();
    if (v.isEmpty || v == 'null') return null;
    if (v.startsWith('http')) return v;
    final site = kLegacyApi.replaceFirst(RegExp(r'/api/?$'), '');
    return '$site/${v.replaceFirst(RegExp(r'^/+'), '')}';
  }

  List<Widget> parseElementToWidget(List<PageElement> elements) {
    List<Widget> widgets = [];

    for (int i = 0; i < elements.length; i++) {
      final element = elements[i];

      Widget? child;

      if (element is MobilePromoBanner) {
        child = BannerCarouselWidget(
          title: element.title,
          banners: element.items,
          tabName: widget.tabName,
          height: element.bannerHeight,
        );
      } else if (element is MobileSuggestionGrid) {
        child = MobileSuggestionProducts(
          title: element.title,
          config: element.config,
          products: element.items,
          tabName: widget.tabName,
        );
      } else if (element is Mobile3DIconTrayElement) {
        child = Mobile3dIconTrayComponent(
          element: element,
          tabName: widget.tabName,
        );
      } else if (element is MobileBudgetDealsElement) {
        child = MobileBudgetDealsComponent(
          element: element,
          tabName: widget.tabName,
        );
      } else if (element is MobileCategoryGridElement) {
        child = MobileCategoryGridComponent(
          element: element,
          tabName: widget.tabName,
        );
      } else if (element is MobileCharmSliderElement) {
        child = MobileCharmSliderWidget(
          element: element,
          tabName: widget.tabName,
        );
      } else if (element is MobileFeaturedSliderElement) {
        child = MobileFeaturedSliderWidget(
          element: element,
          tabName: widget.tabName,
        );
      } else if (element is MobileGridOffersElement) {
        child = MobileGridOffersWidget(
          element: element,
          tabName: widget.tabName,
        );
      } else if (element is MobileOfferStripElement) {
        child = MobileOfferStripWidget(
          element: element,
          tabName: widget.tabName,
        );
      } else if (element is MobileSponsoredBanner) {
        child = MobileSponsoredBannerWidget(
          element: element,
          tabName: widget.tabName,
        );
      } else {
        debugPrint('Unhandled PageElement Widget: ${element.runtimeType}');
      }

      if (child != null) {
        widgets.add(child);

        // Balanced vertical spacing between elements
        if (i < elements.length - 1) {
          widgets.add(const SizedBox(height: 12));
        }
      }
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final Styling styling = widget.rows.styling;
    final children = parseElementToWidget(widget.rows.elements);
    if (children.isEmpty) return const SizedBox.shrink();

    // Everything below comes from the admin panel's row settings; empty / zero
    // values fall back to the app's default look.
    final bg = _color(styling.backgroud_color) ?? Colors.white;
    final radius = _num(styling.border_radius);
    final borderW = _num(styling.border_width);
    final borderColor = _color(styling.border_color) ?? Colors.transparent;
    final bgImage = _imageUrl(styling.backgroud_image);
    final height = _num(styling.height);

    Widget content = Container(
      height: height > 0 ? height : null,
      margin: _box(styling.margin),
      padding: _box(styling.padding) ?? const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      clipBehavior: radius > 0 ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius > 0 ? BorderRadius.circular(radius) : null,
        border: borderW > 0 && styling.border_style != 'none'
            ? Border.all(color: borderColor, width: borderW)
            : null,
        image: bgImage == null
            ? null
            : DecorationImage(image: NetworkImage(bgImage), fit: BoxFit.cover, onError: (_, __) {}),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(position: _slideAnimation, child: content),
    );
  }
}
