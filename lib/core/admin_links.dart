import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/core/nav.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Opens a link saved on an admin-panel mobile element (banner, offer card,
/// category tile …). Accepts what admins actually type:
///  * product slug ("kyaso-pack-of-4-wall-mount…") or https://xotic.in/detail/123
///  * https://xotic.in/category_product/12, https://xotic.in/search?q=shoes
///  * any other website → in-app browser
/// Empty / "#" links do nothing.
Future<void> openAdminLink(BuildContext context, String? link, {String title = ''}) async {
  final raw = (link ?? '').trim();
  if (raw.isEmpty || raw == '#' || raw.toLowerCase() == 'null') return;

  final uri = Uri.tryParse(raw);
  final host = uri?.host.toLowerCase() ?? '';
  if (host.isNotEmpty && !host.endsWith('xotic.in')) {
    await openWebPage(context, raw);
    return;
  }

  try {
    final res = await ApiClient.instance.get('catalog/resolve_link.php', query: {'link': raw});
    if (!context.mounted) return;
    final d = (res['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    switch (asString(d['type'])) {
      case 'product':
        openProduct(context, asInt(d['product_id']));
        break;
      case 'category':
        context.push('/ProductsViewer', extra: {
          'url': '/search_products.php?category_id=${asInt(d['category_id'])}',
          'title': asString(d['title']).isNotEmpty ? asString(d['title']) : (title.isNotEmpty ? title : 'Products'),
        });
        break;
      case 'search':
        final q = asString(d['query']);
        context.push('/ProductsViewer', extra: {
          'url': '/search_products.php?q=${Uri.encodeQueryComponent(q)}',
          'title': title.isNotEmpty ? title : q,
        });
        break;
      case 'web':
        await openWebPage(context, asString(d['url'], raw));
        break;
    }
  } catch (e) {
    debugPrint('openAdminLink($raw): $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this right now. Please try again.')),
      );
    }
  }
}

const _defaultElementNames = {
  'promo banner', 'banner', 'banner carousel', 'charm slider', 'offer strip', 'category grid',
  'featured slider', 'grid offers', 'budget deals', '3d icon tray', 'icon tray',
  'sponsored banner', 'suggestion grid', 'product gallery', 'mobile banner',
};

/// Admin elements are created with their type as the name ("Promo Banner").
/// That internal name should not be shown to shoppers as a heading.
String elementHeading(String title) {
  final t = title.trim();
  final key = t.toLowerCase().replaceAll(RegExp(r'^mobile[\s-]+'), '').replaceAll('-', ' ');
  return _defaultElementNames.contains(key) ? '' : t;
}
