import 'package:exotic/controllers/Homescreen/Categories/src/categories_tile.dart';
import 'package:exotic/data/providers/categories_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SubCategoriesBuilder extends StatefulWidget {
  const SubCategoriesBuilder({super.key});

  @override
  State<SubCategoriesBuilder> createState() => _SubCategoriesBuilderState();
}

class _SubCategoriesBuilderState extends State<SubCategoriesBuilder> {
  @override
  Widget build(BuildContext context) {
    return Consumer<CategoriesProvider>(
      builder: (context, provider, child) {
        var currentCategory = provider.currentCategory;

        // Nothing selected yet → select the first top-level category.
        if (currentCategory == null && provider.topLevelCategories.isNotEmpty) {
          currentCategory = provider.topLevelCategories.first;
          final first = currentCategory;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (provider.currentCategory == null) provider.setCurrentCategory(first);
          });
        }

        if (currentCategory == null) {
          return const Center(
            child: Text('Pick a category', style: TextStyle(color: Color(0xFF6B7280))),
          );
        }

        // Get subcategories for selected category
        final subcategories = provider.getChildren(currentCategory.id);

        // Filter out subcategories with no children
        final validSubcategories =
            subcategories
                .where((subcat) => provider.getChildren(subcat.id).isNotEmpty)
                .toList();

        if (validSubcategories.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'More products are coming soon in this category.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF6B7280), height: 1.4),
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: validSubcategories.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final subcat = validSubcategories[index];
            final products = provider.getChildren(subcat.id);

            return CategoryTile(
              id: int.parse(subcat.catIds!),
              title: subcat.name,
              products: products,
            );
          },
        );
      },
    );
  }
}
