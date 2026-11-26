import 'package:exotic/Test/HomepagesTesting/model/interactions/elements/exoticPage.dart';
import 'package:exotic/Test/HomepagesTesting/model/interactions/providers/interaction_provider.dart';
import 'package:exotic/controllers/Homescreen/Homepage/pageComponent.dart';
import 'package:exotic/data/blocs/homescreen/homepage/bloc/homepage_bloc.dart';
import 'package:exotic/data/models/Homepage/PageModel.dart';
import 'package:exotic/data/models/homepage_page_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

class ExoticSliverBody extends StatelessWidget {
  final List<HomepagePageModel> tabs;

  const ExoticSliverBody({
    super.key,
    required this.tabs,
    required this.controller,
  });

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    if (tabs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return TabBarView(
      controller: controller,
      children:
          tabs.map((tab) {
            return BlocBuilder<HomepageBloc, HomepageState>(
              buildWhen: (previous, current) {
                if (current is HomepageTabLoadingState) {
                  context.read<InteractionTestProvider>().addInteraction(
                    Exoticpage(
                      tabBarName: '${tab.slug}',
                      pageName: 'Home-screen',
                      isTabBar: true,
                      createdAt: DateTime.now().toString(),
                      interactionId: 01,
                      interactionType: 'page',
                      updatedAt: DateTime.now().toString(),
                    ),
                  );
                  return current.slug == tab.slug;
                }
                if (current is HomepageApiFetchedState) {
                  return current.slug == tab.slug;
                }
                if (current is HomepageTabErrorState) {
                  return current.slug == tab.slug;
                }
                return false;
              },
              builder: (context, state) {
                if (state is HomepageTabLoadingState &&
                    state.slug == tab.slug) {
                  return _buildShimmer();
                }

                if (state is HomepageApiFetchedState &&
                    state.slug == tab.slug) {
                  final Map<String, dynamic> pageData = state.data;
                  return RefreshIndicator(
                    color: const Color(0xFF7C3AED),
                    onRefresh: () => _refresh(context, tab.slug),
                    child: Pagecomponent(
                      // New key whenever the admin content changes, so every
                      // element rebuilds with the saved data.
                      key: ValueKey(pageData.hashCode),
                      pageData: Pagemodel.fromJson(pageData),
                      tabName: state.slug,
                    ),
                  );
                }

                if (state is HomepageTabErrorState && state.slug == tab.slug) {
                  return _TabError(
                    message: state.message,
                    onRetry: () => context.read<HomepageBloc>().add(
                      HomepageApiFetcingEvent(Slug: tab.slug, force: true),
                    ),
                  );
                }

                return _buildShimmer();
              },
            );
          }).toList(),
    );
  }

  /// Pull-to-refresh: re-download this screen and wait until it is done.
  Future<void> _refresh(BuildContext context, String slug) async {
    final bloc = context.read<HomepageBloc>();
    final done = bloc.stream
        .firstWhere((s) => s is HomepageTabRefreshedState && s.slug == slug)
        .timeout(const Duration(seconds: 25), onTimeout: () => HomepageTabRefreshedState(slug));
    bloc.add(HomepageApiFetcingEvent(Slug: slug, force: true, silent: true));
    await done;
  }

  Widget _buildShimmer() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner shimmer
          _shimmerBox(height: 160, borderRadius: 16),
          const SizedBox(height: 12),

          // Row of dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              4,
              (i) => Container(
                width: i == 0 ? 24 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Category grid shimmer
          _shimmerBox(height: 12, width: 140, borderRadius: 6),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 10,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 20,
              crossAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemBuilder:
                (_, __) => Shimmer.fromColors(
                  baseColor: Colors.grey.shade200,
                  highlightColor: Colors.grey.shade50,
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 40,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
          ),

          const SizedBox(height: 20),

          // Section title shimmer
          _shimmerBox(height: 20, width: 180, borderRadius: 6),
          const SizedBox(height: 14),

          // Horizontal cards shimmer
          SizedBox(
            height: 185,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder:
                  (_, __) =>
                      _shimmerBox(height: 185, width: 148, borderRadius: 16),
            ),
          ),

          const SizedBox(height: 20),

          // Section title shimmer
          _shimmerBox(height: 20, width: 160, borderRadius: 6),
          const SizedBox(height: 14),

          // Product grid shimmer
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.65,
            ),
            itemBuilder: (_, __) => _shimmerBox(borderRadius: 16),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _shimmerBox({
    double? height,
    double? width,
    double borderRadius = 12,
  }) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: Container(
        height: height,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class _TabError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _TabError({required this.message, required this.onRetry});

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
              decoration: const BoxDecoration(color: Color(0xFFF3EEFF), shape: BoxShape.circle),
              child: const Icon(Icons.wifi_off_rounded, color: Color(0xFF7C3AED), size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563), height: 1.4),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              ),
              onPressed: onRetry,
              child: const Text('Try again', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
