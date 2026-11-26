import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:exotic/data/blocs/searchProduct/bloc/search_product_bloc.dart';

class Searchquerysectioncomponent extends StatefulWidget {
  final TextEditingController? controller;

  const Searchquerysectioncomponent({super.key, this.controller});

  @override
  State<Searchquerysectioncomponent> createState() =>
      _SearchquerysectioncomponentState();
}

class _SearchquerysectioncomponentState
    extends State<Searchquerysectioncomponent> {
  late TextEditingController controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? TextEditingController();
    controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    controller.removeListener(_onTextChanged);
    if (widget.controller == null) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onTextChanged() {
    final text = controller.text;

    /// 🔥 Debounce logic (VERY IMPORTANT)
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (text.isNotEmpty) {
        context.read<SearchProductBloc>().add(
          SearchProductSearchingEvent(query: text),
        );
      } else {
        context.read<SearchProductBloc>().add(SearchProductClearEvent());
      }
    });

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onSubmitted: (value) {
        final q = value.trim();
        if (q.isEmpty) return;
        context.push(
          "/ProductsViewer",
          extra: {"url": "/search_products.php?q=${Uri.encodeQueryComponent(q)}", "title": q},
        );
      },
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w400,
        color: Colors.black87,
      ),
      decoration: InputDecoration(
        hintText: 'Search...',
        hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontFamily: 'Roboto',
          color: Colors.grey.shade500,
          fontWeight: FontWeight.w400,
        ),
        border: InputBorder.none,
        suffixIcon:
            controller.text.isNotEmpty
                ? IconButton(
                  icon: const Icon(Icons.clear, size: 20, color: Colors.grey),
                  onPressed: () {
                    controller.clear();
                  },
                )
                : null,
      ),
    );
  }
}
