import 'package:exotic/controllers/Reviews/reviewsController.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/blocs/reviews/reviews_bloc.dart';
import 'package:exotic/data/providers/reviews_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Full-screen ratings & reviews of a product, opened from the product page.
class ProductReviewsScreen extends StatefulWidget {
  final int productId;
  final String? productName;
  const ProductReviewsScreen({super.key, required this.productId, this.productName});

  @override
  State<ProductReviewsScreen> createState() => _ProductReviewsScreenState();
}

class _ProductReviewsScreenState extends State<ProductReviewsScreen> {
  final ReviewsProvider _provider = ReviewsProvider();
  late final ReviewsBloc _bloc = ReviewsBloc()..add(FetchReviewsEvent(widget.productId));

  @override
  void dispose() {
    _bloc.close();
    _provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: Scaffold(
        backgroundColor: XColors.bg,
        appBar: AppBar(
          backgroundColor: XColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ratings & Reviews', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              if ((widget.productName ?? '').isNotEmpty)
                Text(widget.productName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ],
          ),
        ),
        body: BlocConsumer<ReviewsBloc, ReviewsState>(
          listener: (context, state) {
            if (state is ReviewsLoadedState) _provider.setReviewsData(state.reviewsData);
          },
          builder: (context, state) {
            if (state is ReviewsErrorState && _provider.reviewsData == null) {
              return XErrorView(
                message: state.errorMessage,
                onRetry: () => _bloc.add(FetchReviewsEvent(widget.productId)),
              );
            }
            return ReviewsBody(reviewsProvider: _provider);
          },
        ),
      ),
    );
  }
}
