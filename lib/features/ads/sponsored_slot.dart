import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:exotic/core/admin_links.dart';
import 'package:exotic/core/nav.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'ad_models.dart';
import 'ads_repository.dart';

/// One sponsored slot (`page` + `position`) of the app.
///
/// Renders nothing while loading or when the server has no ads, and grows in
/// smoothly when ads arrive. Product ads show as a horizontal row of compact
/// cards; banner ads show as a rounded creative at its real aspect ratio.
class SponsoredSlot extends StatefulWidget {
  final String page;
  final String position;
  final int? categoryId;
  final String? keyword;
  final int? excludeProductId;
  final int limit;

  /// Space around the slot when it has content (none when it is empty).
  final EdgeInsetsGeometry margin;

  const SponsoredSlot({
    super.key,
    required this.page,
    required this.position,
    this.categoryId,
    this.keyword,
    this.excludeProductId,
    this.limit = 4,
    this.margin = const EdgeInsets.symmetric(vertical: 6),
  });

  @override
  State<SponsoredSlot> createState() => _SponsoredSlotState();
}

class _SponsoredSlotState extends State<SponsoredSlot> {
  AdSlotResult? _result;
  final Set<String> _failedBanners = {};
  String _key = '';

  String get _screen => '${widget.page}/${widget.position}';

  String _slotKey() => AdsRepository.slotKey(
        page: widget.page.trim().toLowerCase(),
        position: widget.position.trim().toLowerCase(),
        categoryId: widget.categoryId,
        keyword: widget.keyword,
        excludeProductId: widget.excludeProductId,
        limit: widget.limit.clamp(1, 10),
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SponsoredSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_slotKey() != _key) {
      _result = null;
      _failedBanners.clear();
      _load();
    }
  }

  void _load() {
    final key = _slotKey();
    _key = key;
    // Cached → render synchronously, no animation on remount.
    final cached = AdsRepository.instance.peek(key);
    if (cached != null) {
      _result = cached;
      return;
    }
    AdsRepository.instance
        .fetchSlot(
          page: widget.page,
          position: widget.position,
          categoryId: widget.categoryId,
          keyword: widget.keyword,
          excludeProductId: widget.excludeProductId,
          limit: widget.limit,
        )
        .then((r) {
      if (mounted && key == _key) setState(() => _result = r);
    });
  }

  void _onBannerFailed(String token) {
    if (_failedBanners.contains(token)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _failedBanners.add(token));
    });
  }

  @override
  Widget build(BuildContext context) {
    final ads = _result?.ads ?? const <SponsoredAd>[];
    final banners = ads.where((a) => a.isBanner && !_failedBanners.contains(a.token)).toList();
    final products = ads.where((a) => !a.isBanner).toList();
    final title = _result?.placement?.title ?? 'Sponsored';

    Widget child;
    if (banners.isNotEmpty) {
      child = Padding(
        key: const ValueKey('banners'),
        padding: widget.margin,
        child: _BannerSection(ads: banners, screen: _screen, onFailed: _onBannerFailed),
      );
    } else if (products.isNotEmpty) {
      child = Padding(
        key: const ValueKey('products'),
        padding: widget.margin,
        child: _ProductSection(title: title, ads: products, screen: _screen),
      );
    } else {
      child = const SizedBox(key: ValueKey('empty'), width: double.infinity);
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: child,
      ),
    );
  }
}

// ── Shared bits ────────────────────────────────────────────────────────────

/// Reports an impression once the child has been ≥50% visible for ≥1s.
class _ImpressionTracker extends StatefulWidget {
  final String token;
  final String screen;
  final Widget child;

  const _ImpressionTracker({super.key, required this.token, required this.screen, required this.child});

  @override
  State<_ImpressionTracker> createState() => _ImpressionTrackerState();
}

class _ImpressionTrackerState extends State<_ImpressionTracker> {
  final Key _key = UniqueKey();
  Timer? _timer;
  bool _done = false;

  void _onVisibility(VisibilityInfo info) {
    if (_done || !mounted) return;
    if (info.visibleFraction >= 0.5) {
      _timer ??= Timer(const Duration(seconds: 1), () {
        _done = true;
        AdsRepository.instance.reportImpression(widget.token, screen: widget.screen);
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(key: _key, onVisibilityChanged: _onVisibility, child: widget.child);
  }
}

class _AdPill extends StatelessWidget {
  const _AdPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: XColors.faint),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Text(
        'Ad',
        style: TextStyle(fontSize: 10.5, height: 1.3, fontWeight: FontWeight.w600, color: XColors.muted),
      ),
    );
  }
}

void _openTarget(BuildContext context, SponsoredAd ad, String screen) {
  final t = ad.target;
  switch (t.type) {
    case 'product':
      final pid = t.productId > 0 ? t.productId : (ad.product?.id ?? 0);
      if (pid <= 0) return;
      openProduct(context, pid);
      break;
    case 'brand':
      final name = t.brandName.isNotEmpty ? t.brandName : (ad.banner?.brandName ?? '');
      if (name.isEmpty) {
        if (t.url.isEmpty) return;
        unawaited(openAdminLink(context, t.url, title: ad.displayName));
      } else {
        context.push('/ProductsViewer', extra: {
          'url': '/search_products.php?brand=${Uri.encodeQueryComponent(name)}',
          'title': name,
        });
      }
      break;
    case 'url':
      if (t.url.isEmpty) return;
      unawaited(openAdminLink(context, t.url, title: ad.displayName));
      break;
    default:
      return;
  }
  // Navigation already started — billing happens in the background.
  AdsRepository.instance.reportClick(ad.token, screen: screen);
}

bool _hasTarget(SponsoredAd ad) {
  final t = ad.target;
  switch (t.type) {
    case 'product':
      return t.productId > 0 || (ad.product?.id ?? 0) > 0;
    case 'brand':
      return t.brandName.isNotEmpty || (ad.banner?.brandName ?? '').isNotEmpty || t.url.isNotEmpty;
    case 'url':
      return t.url.isNotEmpty;
    default:
      return false;
  }
}

// ── Product ads ────────────────────────────────────────────────────────────

class _ProductSection extends StatelessWidget {
  final String title;
  final List<SponsoredAd> ads;
  final String screen;

  const _ProductSection({required this.title, required this.ads, required this.screen});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final cardWidth = ((w - 24 - 20) / 2.6).clamp(118.0, 170.0);
    return Container(
      color: XColors.surface,
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: XColors.text),
                  ),
                ),
                const SizedBox(width: 6),
                const _AdPill(),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < ads.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    SizedBox(
                      width: cardWidth,
                      child: _ImpressionTracker(
                        key: ValueKey(ads[i].token),
                        token: ads[i].token,
                        screen: screen,
                        child: _ProductAdCard(ad: ads[i], screen: screen),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductAdCard extends StatelessWidget {
  final SponsoredAd ad;
  final String screen;

  const _ProductAdCard({required this.ad, required this.screen});

  @override
  Widget build(BuildContext context) {
    final p = ad.product!;
    final showMrp = p.mrp > 0 && p.mrp > p.price;
    return Semantics(
      label: 'Sponsored: ${p.name}',
      button: true,
      excludeSemantics: true,
      child: Material(
        color: XColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: XColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openTarget(context, ad, screen),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ColoredBox(
                      color: XColors.divider,
                      child: (p.image ?? '').isEmpty
                          ? const _ImageFallback()
                          : CachedNetworkImage(
                              imageUrl: p.image!,
                              fit: BoxFit.contain,
                              fadeInDuration: const Duration(milliseconds: 150),
                              placeholder: (_, __) => const SizedBox.expand(),
                              errorWidget: (_, __, ___) => const _ImageFallback(),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  p.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, height: 1.3, color: XColors.textBody),
                ),
                const Spacer(),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: inr(p.price),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: XColors.text),
                    ),
                    if (showMrp) ...[
                      const TextSpan(text: '  '),
                      TextSpan(
                        text: inr(p.mrp),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: XColors.faint,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (p.discountPercent > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${p.discountPercent}% off',
                    maxLines: 1,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: XColors.success),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Icon(Icons.image_outlined, color: XColors.faint, size: 28));
  }
}

// ── Banner ads ─────────────────────────────────────────────────────────────

class _BannerSection extends StatefulWidget {
  final List<SponsoredAd> ads;
  final String screen;
  final void Function(String token) onFailed;

  const _BannerSection({required this.ads, required this.screen, required this.onFailed});

  @override
  State<_BannerSection> createState() => _BannerSectionState();
}

class _BannerSectionState extends State<_BannerSection> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final ads = widget.ads;
    final ratio = ads.first.banner!.aspectRatio;
    if (ads.length == 1) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: AspectRatio(aspectRatio: ratio, child: _banner(ads.first)),
      );
    }
    final current = _page.clamp(0, ads.length - 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(builder: (context, c) {
          final h = (c.maxWidth - 24) / ratio;
          return SizedBox(
            height: h,
            child: PageView.builder(
              itemCount: ads.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _banner(ads[i]),
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < ads.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == current ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == current ? XColors.primary : XColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _banner(SponsoredAd ad) {
    final b = ad.banner!;
    final tappable = _hasTarget(ad);
    return _ImpressionTracker(
      key: ValueKey(ad.token),
      token: ad.token,
      screen: widget.screen,
      child: Semantics(
        label: 'Sponsored: ${ad.displayName}',
        button: tappable,
        excludeSemantics: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: XColors.divider,
                child: CachedNetworkImage(
                  imageUrl: b.image,
                  fit: BoxFit.cover,
                  fadeInDuration: const Duration(milliseconds: 150),
                  placeholder: (_, __) => const SizedBox.expand(),
                  errorWidget: (_, __, ___) {
                    widget.onFailed(ad.token);
                    return const SizedBox.shrink();
                  },
                ),
              ),
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    ad.label,
                    style: const TextStyle(fontSize: 10.5, height: 1.3, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ),
              if (tappable)
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: () => _openTarget(context, ad, widget.screen)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
