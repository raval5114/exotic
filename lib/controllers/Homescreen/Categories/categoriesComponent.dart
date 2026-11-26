import 'package:exotic/controllers/src/appbar.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/domains/homesrceen/categories/categories.dart';
import 'package:exotic/data/models/Interaction/interactions.dart';
import 'package:exotic/data/models/categories.dart';
import 'package:exotic/data/providers/categories_provider.dart';
import 'package:exotic/data/providers/interaction_provider.dart';
import 'package:exotic/utils/cachedImage.dart';
import 'package:exotic/utils/injection.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Categories screen — Flipkart-style: category rail on the left, the selected
/// category's groups on the right. Uses live categories from the admin panel;
/// falls back to sample categories while the live list is empty.
class CategoriesComponent extends StatefulWidget {
  const CategoriesComponent({super.key});

  @override
  State<CategoriesComponent> createState() => _CategoriesComponentState();
}

class _CategoriesComponentState extends State<CategoriesComponent> {
  bool _loading = false;
  final _rightScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<InteractionProvider>().addInteraction(
            interactionType: InteractionType.categoryPage,
            pageName: 'category-page',
          );
      final provider = context.read<CategoriesProvider>();
      // Splash normally loads them; refresh when empty or still on samples.
      if (provider.categories.isEmpty || CategoriesRepo.usingMock) _reload(silent: provider.categories.isNotEmpty);
    });
  }

  @override
  void dispose() {
    _rightScroll.dispose();
    super.dispose();
  }

  Future<void> _reload({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final raw = await getit<CategoriesRepo>().getCategories();
      if (!mounted) return;
      final provider = context.read<CategoriesProvider>();
      final fresh = raw.map(Category.fromJson).toList();
      final selected = provider.currentCategory;
      provider.setCategories(fresh);
      // Keep the selection if it still exists, otherwise start at the first one.
      final keep = selected == null ? null : fresh.where((c) => c.id == selected.id).firstOrNull;
      final top = provider.topLevelCategories;
      if (keep != null) {
        provider.setCurrentCategory(keep);
      } else if (top.isNotEmpty) {
        provider.setCurrentCategory(top.first);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _select(Category c) {
    final provider = context.read<CategoriesProvider>();
    if (provider.currentCategory?.id == c.id) return;
    provider.setCurrentCategory(c);
    context.read<InteractionProvider>().addInteraction(
          interactionType: InteractionType.categoryParentItem,
          pageName: 'category-parent-item:${c.name}',
        );
    if (_rightScroll.hasClients) _rightScroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CategoriesProvider>();
    final top = provider.topLevelCategories;
    Category? current = provider.currentCategory;
    if (top.isNotEmpty && (current == null || !top.any((c) => c.id == current!.id))) {
      current = top.first;
      final first = current;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<CategoriesProvider>().setCurrentCategory(first);
      });
    }

    Widget body;
    if (top.isEmpty) {
      body = _loading
          ? const _CategoriesSkeleton()
          : XErrorView(
              icon: Icons.category_outlined,
              message: 'We couldn\'t load categories right now.',
              onRetry: _reload,
            );
    } else {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CategoryRail(categories: top, selectedId: current!.id, onSelect: _select),
          Expanded(
            child: RefreshIndicator(
              color: XColors.primary,
              onRefresh: () => _reload(silent: true),
              child: _CategoryDetail(
                key: ValueKey(current.id),
                category: current,
                provider: provider,
                controller: _rightScroll,
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const ExoticAppBar(),
      body: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: body),
    );
  }
}

/* ───────────────────────────── Navigation ───────────────────────────── */

void _openCategory(BuildContext context, Category c) {
  context.read<InteractionProvider>().addInteraction(
        interactionType: InteractionType.categoryChildItem,
        pageName: 'category-child-item:${c.name}',
      );
  // Sample categories have no real id → search their name instead.
  final url = c.isSample
      ? '/search_products.php?q=${Uri.encodeQueryComponent(c.name)}'
      : '/search_products.php?category_id=${c.id}';
  context.push('/ProductsViewer', extra: {'url': url, 'title': c.name});
}

/* ───────────────────────────── Left rail ───────────────────────────── */

class _CategoryRail extends StatelessWidget {
  final List<Category> categories;
  final String selectedId;
  final ValueChanged<Category> onSelect;
  const _CategoryRail({required this.categories, required this.selectedId, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      color: XColors.bg,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: categories.length,
        itemBuilder: (context, i) {
          final c = categories[i];
          final selected = c.id == selectedId;
          return InkWell(
            onTap: () => onSelect(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              color: selected ? Colors.white : Colors.transparent,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (selected)
                    Positioned(
                      left: -6,
                      top: 4,
                      bottom: 4,
                      child: Container(
                        width: 3.5,
                        decoration: const BoxDecoration(
                          color: XColors.primary,
                          borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                        ),
                      ),
                    ),
                  Column(
                    children: [
                      _CategoryImage(
                        category: c,
                        size: 48,
                        radius: 14,
                        background: selected ? XColors.primarySoft : Colors.white,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.2,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? XColors.primary : XColors.textBody,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/* ───────────────────────────── Right panel ───────────────────────────── */

class _CategoryDetail extends StatelessWidget {
  final Category category;
  final CategoriesProvider provider;
  final ScrollController controller;
  const _CategoryDetail({super.key, required this.category, required this.provider, required this.controller});

  @override
  Widget build(BuildContext context) {
    final groups = provider.getChildren(category.id);
    final withItems = groups.where((g) => provider.getChildren(g.id).isNotEmpty).toList();
    final loose = groups.where((g) => provider.getChildren(g.id).isEmpty).toList();

    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      slivers: [
        SliverToBoxAdapter(child: _HeaderCard(category: category, groupCount: groups.length)),
        if (groups.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.storefront_outlined, size: 40, color: XColors.faint),
                  const SizedBox(height: 10),
                  Text('Explore everything in ${category.name}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: XColors.muted, fontSize: 13)),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () => _openCategory(context, category),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: XColors.primary,
                      side: const BorderSide(color: XColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Shop now', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        for (final g in withItems) ...[
          SliverToBoxAdapter(child: _GroupHeader(group: g)),
          _LeafGrid(items: provider.getChildren(g.id)),
        ],
        if (loose.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _GroupHeader(
              group: category,
              titleOverride: withItems.isEmpty ? 'Shop by type' : 'More in ${category.name}',
            ),
          ),
          _LeafGrid(items: loose),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final Category category;
  final int groupCount;
  const _HeaderCard({required this.category, required this.groupCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openCategory(context, category),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                colors: [Color(0xFFF3EBFF), Color(0xFFFCE7F0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: XColors.text),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        groupCount > 0 ? 'Explore $groupCount collections' : 'Top picks for you',
                        style: const TextStyle(fontSize: 12, color: XColors.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: XColors.primary, borderRadius: BorderRadius.circular(20)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('View all', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final Category group;
  final String? titleOverride;
  const _GroupHeader({required this.group, this.titleOverride});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 18, 6, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              titleOverride ?? group.name,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: XColors.text),
            ),
          ),
          TextButton(
            onPressed: () => _openCategory(context, group),
            style: TextButton.styleFrom(
              foregroundColor: XColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('See all', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _LeafGrid extends StatelessWidget {
  final List<Category> items;
  const _LeafGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 0.78,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final c = items[i];
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openCategory(context, c),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: _CategoryImage(
                        category: c,
                        size: double.infinity,
                        radius: 16,
                        background: _tints[i % _tints.length].$1,
                        iconColor: _tints[i % _tints.length].$2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      c.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, height: 1.2, color: XColors.textBody, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            );
          },
          childCount: items.length,
        ),
      ),
    );
  }
}

/* ───────────────────────────── Image / icon ───────────────────────────── */

/// Soft tiles in the app's own colours (used when a category has no photo).
const _tints = <(Color, Color)>[
  (XColors.primarySoft, XColors.primary),
  (Color(0xFFFCE7F0), XColors.pink),
  (XColors.successSoft, XColors.success),
  (XColors.warningSoft, XColors.warning),
];

class _CategoryImage extends StatelessWidget {
  final Category category;
  final double size;
  final double radius;
  final Color background;
  final Color iconColor;
  const _CategoryImage({
    required this.category,
    required this.size,
    required this.radius,
    this.background = XColors.bg,
    this.iconColor = XColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final photo = category.photo ?? '';
    final hasPhoto = photo.startsWith('http');
    return Container(
      width: size.isFinite ? size : null,
      height: size.isFinite ? size : null,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
      clipBehavior: Clip.antiAlias,
      child: hasPhoto
          ? AppCachedImage(imageUrl: photo, fit: BoxFit.cover)
          : LayoutBuilder(
              builder: (context, box) => Icon(
                _iconFor(category.name),
                color: iconColor,
                size: (box.maxWidth.isFinite ? box.maxWidth : 48) * 0.46,
              ),
            ),
    );
  }
}

IconData _iconFor(String name) {
  final n = name.toLowerCase();
  const map = <String, IconData>{
    'mobile': Icons.smartphone_rounded, 'phone': Icons.smartphone_rounded, 'charger': Icons.battery_charging_full_rounded,
    'power bank': Icons.battery_full_rounded, 'case': Icons.phone_iphone_rounded, 'cable': Icons.cable_rounded,
    'watch': Icons.watch_rounded, 'band': Icons.watch_rounded, 'earbud': Icons.headphones_rounded,
    'headphone': Icons.headphones_rounded, 'earphone': Icons.headphones_rounded, 'speaker': Icons.speaker_rounded,
    'soundbar': Icons.speaker_group_rounded, 'audio': Icons.headphones_rounded, 'laptop': Icons.laptop_rounded,
    'computer': Icons.computer_rounded, 'keyboard': Icons.keyboard_rounded, 'mouse': Icons.mouse_rounded,
    'monitor': Icons.desktop_windows_rounded, 'printer': Icons.print_rounded, 'camera': Icons.photo_camera_rounded,
    'dslr': Icons.photo_camera_rounded, 'tripod': Icons.videocam_rounded, 'memory': Icons.sd_card_rounded,
    'electronic': Icons.devices_other_rounded, 'television': Icons.tv_rounded, 'refrigerator': Icons.kitchen_rounded,
    'washing': Icons.local_laundry_service_rounded, 'air condition': Icons.ac_unit_rounded, 'fan': Icons.wind_power_rounded,
    'mixer': Icons.blender_rounded, 'kettle': Icons.coffee_maker_rounded, 'iron': Icons.iron_rounded,
    'fryer': Icons.soup_kitchen_rounded, 'appliance': Icons.kitchen_rounded, 'men': Icons.man_rounded,
    'women': Icons.woman_rounded, 'shirt': Icons.checkroom_rounded, 'jean': Icons.checkroom_rounded,
    'trouser': Icons.checkroom_rounded, 'kurta': Icons.checkroom_rounded, 'kurti': Icons.checkroom_rounded,
    'saree': Icons.checkroom_rounded, 'dress': Icons.checkroom_rounded, 'top': Icons.checkroom_rounded,
    'lehenga': Icons.checkroom_rounded, 'jacket': Icons.checkroom_rounded, 'fashion': Icons.checkroom_rounded,
    'shoe': Icons.directions_walk_rounded, 'sneaker': Icons.directions_run_rounded, 'footwear': Icons.directions_walk_rounded,
    'sandal': Icons.directions_walk_rounded, 'heel': Icons.directions_walk_rounded, 'slipper': Icons.directions_walk_rounded,
    'bag': Icons.shopping_bag_rounded, 'wallet': Icons.account_balance_wallet_rounded, 'sunglass': Icons.visibility_rounded,
    'belt': Icons.style_rounded, 'jewel': Icons.diamond_rounded, 'accessor': Icons.diamond_outlined,
    'lipstick': Icons.brush_rounded, 'makeup': Icons.brush_rounded, 'kajal': Icons.brush_rounded, 'nail': Icons.brush_rounded,
    'foundation': Icons.face_retouching_natural_rounded, 'skin': Icons.face_rounded, 'face': Icons.face_rounded,
    'moistur': Icons.water_drop_rounded, 'sunscreen': Icons.wb_sunny_rounded, 'serum': Icons.science_rounded,
    'hair': Icons.content_cut_rounded, 'shampoo': Icons.sanitizer_rounded, 'perfume': Icons.spa_rounded,
    'fragrance': Icons.spa_rounded, 'deodor': Icons.spa_rounded, 'attar': Icons.spa_rounded, 'beauty': Icons.face_retouching_natural_rounded,
    'kitchen': Icons.kitchen_rounded, 'cookware': Icons.soup_kitchen_rounded, 'dinner': Icons.dinner_dining_rounded,
    'storage': Icons.inventory_2_rounded, 'bottle': Icons.water_drop_rounded, 'decor': Icons.wallpaper_rounded,
    'clock': Icons.access_time_rounded, 'light': Icons.lightbulb_rounded, 'bedsheet': Icons.bed_rounded,
    'curtain': Icons.curtains_rounded, 'cushion': Icons.weekend_rounded, 'towel': Icons.dry_cleaning_rounded,
    'bath': Icons.bathtub_rounded, 'toothbrush': Icons.clean_hands_rounded, 'home': Icons.home_rounded,
    'toy': Icons.toys_rounded, 'puzzle': Icons.extension_rounded, 'game': Icons.casino_rounded, 'remote control': Icons.smart_toy_rounded,
    'baby': Icons.child_friendly_rounded, 'diaper': Icons.child_care_rounded, 'feeding': Icons.baby_changing_station_rounded,
    'vitamin': Icons.medication_rounded, 'protein': Icons.fitness_center_rounded, 'joint': Icons.healing_rounded,
    'ayurveda': Icons.eco_rounded, 'health': Icons.health_and_safety_rounded, 'grocery': Icons.local_grocery_store_rounded,
    'fruit': Icons.eco_rounded, 'tea': Icons.emoji_food_beverage_rounded, 'coffee': Icons.coffee_rounded,
    'snack': Icons.cookie_rounded, 'spice': Icons.local_fire_department_rounded, 'food': Icons.restaurant_rounded,
    'yoga': Icons.self_improvement_rounded, 'dumbbell': Icons.fitness_center_rounded, 'resistance': Icons.fitness_center_rounded,
    'gym': Icons.fitness_center_rounded, 'fitness': Icons.fitness_center_rounded, 'cricket': Icons.sports_cricket_rounded,
    'badminton': Icons.sports_tennis_rounded, 'football': Icons.sports_soccer_rounded, 'cycl': Icons.pedal_bike_rounded,
    'sport': Icons.sports_basketball_rounded, 'fiction': Icons.auto_stories_rounded, 'self help': Icons.psychology_rounded,
    'exam': Icons.school_rounded, 'children book': Icons.menu_book_rounded, 'book': Icons.menu_book_rounded,
    'notebook': Icons.edit_note_rounded, 'pen': Icons.edit_rounded, 'art': Icons.palette_rounded, 'stationery': Icons.edit_rounded,
    'sofa': Icons.weekend_rounded, 'table': Icons.table_restaurant_rounded, 'tv unit': Icons.tv_rounded,
    'bean bag': Icons.chair_rounded, 'bed': Icons.bed_rounded, 'wardrobe': Icons.door_sliding_rounded,
    'mattress': Icons.king_bed_rounded, 'chair': Icons.chair_alt_rounded, 'furniture': Icons.chair_rounded,
    'living': Icons.weekend_rounded, 'office': Icons.business_center_rounded, 'car': Icons.directions_car_rounded,
    'seat': Icons.airline_seat_recline_normal_rounded, 'helmet': Icons.sports_motorsports_rounded,
    'bike': Icons.two_wheeler_rounded, 'glove': Icons.back_hand_rounded, 'auto': Icons.directions_car_rounded,
    'wheeler': Icons.two_wheeler_rounded, 'media': Icons.movie_rounded, 'wearable': Icons.watch_rounded,
    'smart': Icons.smartphone_rounded,
  };
  for (final e in map.entries) {
    if (n.contains(e.key)) return e.value;
  }
  return Icons.category_rounded;
}

/* ───────────────────────────── Skeleton ───────────────────────────── */

class _CategoriesSkeleton extends StatelessWidget {
  const _CategoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 88,
          color: XColors.bg,
          child: Column(
            children: List.generate(
              7,
              (_) => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Column(children: [
                  XSkeleton(width: 48, height: 48, radius: 14),
                  SizedBox(height: 6),
                  XSkeleton(width: 50, height: 9),
                ]),
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const XSkeleton(height: 64, radius: 14),
                const SizedBox(height: 20),
                const XSkeleton(width: 120, height: 12),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 14,
                  children: List.generate(6, (_) => const XSkeleton(width: 70, height: 70, radius: 16)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
