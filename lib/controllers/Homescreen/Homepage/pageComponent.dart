import 'package:exotic/controllers/Homescreen/Homepage/rowPage.dart';
import 'package:exotic/data/models/Homepage/PageModel.dart';
import 'package:exotic/features/ads/sponsored_slot.dart';
import 'package:flutter/material.dart';

class Pagecomponent extends StatelessWidget {
  final String tabName;
  final Pagemodel pageData;

  const Pagecomponent({
    super.key,
    required this.pageData,
    required this.tabName,
  });

  @override
  Widget build(BuildContext context) {
    final List<Rows> rows = pageData.rows;
    final int midIndex = rows.length ~/ 2;

    return SingleChildScrollView(
      // Always scrollable so pull-to-refresh works even on short pages.
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dynamic Top Ad Placement
          const SponsoredSlot(page: 'homepage', position: 'top', limit: 4),

          ...List.generate(rows.length * 2 - 1, (index) {
            final rowIndex = index ~/ 2;
            if (index.isEven) {
              // Each section row — rowPage.dart handles its own internal padding
              final rowWidget = RowPageComponent(
                rows: rows[rowIndex],
                tabName: tabName,
              );

              // Dynamically inject Middle Ad Placement right after the middle row
              if (rowIndex == midIndex) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    rowWidget,
                    const SponsoredSlot(
                      page: 'homepage',
                      position: 'middle',
                      limit: 6,
                    ),
                  ],
                );
              }

              return rowWidget;
            } else {
              // Section divider — subtle gray stripe between rows
              return const _SectionDivider();
            }
          }),

          // Dynamic Bottom Ad Placement
          const SponsoredSlot(page: 'homepage', position: 'bottom', limit: 6),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Subtle section separator between homepage rows — Flipkart/Myntra style
class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 8,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: const Color(0xFFF1F3F6),
    );
  }
}
