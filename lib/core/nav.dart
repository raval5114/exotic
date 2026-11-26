import 'package:exotic/controllers/products/productShellController.dart';
import 'package:exotic/data/blocs/products/bloc/fetch_products_bloc.dart';
import 'package:exotic/data/blocs/products/bloc/fetch_products_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the product detail screen (same mechanism the home screen uses).
void openProduct(BuildContext context, int productId) {
  if (productId <= 0) return;
  context.read<FetchProductBloc>().add(FetchingSingleProductEvent(productid: '$productId'));
  context.push('/dynamicRoute', extra: () => const ProductsShell());
}

/// Opens a website page (policies, help, seller portal) in an in-app browser.
Future<void> openWebPage(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  final ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the page. Please try again.')),
    );
  }
}
