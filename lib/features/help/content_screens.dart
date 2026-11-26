import 'package:exotic/core/api/api_client.dart';
import 'package:exotic/core/nav.dart';
import 'package:exotic/core/ui/xui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

// Native Help Center, FAQ and policy screens. Content comes from the website
// through GET /api/v1/content/page.php?page=help|faq|privacy|terms|returns.

class _ContentRepo {
  static final Map<String, Map<String, dynamic>> _cache = {};

  static Future<Map<String, dynamic>> load(String page) async {
    final hit = _cache[page];
    if (hit != null) return hit;
    final res = await ApiClient.instance.get('content/page.php', query: {'page': page});
    final data = res['data'];
    if (data is! Map) throw const ApiException('This page is not available right now.');
    return _cache[page] = Map<String, dynamic>.from(data);
  }
}

void openContentPage(BuildContext context, String page) {
  final Widget screen = switch (page) {
    'help' => const HelpCenterScreen(),
    'faq' => const FaqScreen(),
    _ => PolicyScreen(page: page),
  };
  context.push('/dynamicRoute', extra: () => screen);
}

PreferredSizeWidget _appBar(BuildContext context, String title) => AppBar(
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
      title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
    );

/// Loads a page and builds it; shows a loader / retry.
class _Loader extends StatefulWidget {
  final String page;
  final Widget Function(Map<String, dynamic> data) builder;
  const _Loader({required this.page, required this.builder});

  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  late Future<Map<String, dynamic>> _f = _ContentRepo.load(widget.page);

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _f,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: XColors.primary));
          }
          if (snap.hasError || snap.data == null) {
            final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Could not load this page.';
            return XErrorView(message: msg, onRetry: () => setState(() => _f = _ContentRepo.load(widget.page)));
          }
          return widget.builder(snap.data!);
        },
      );
}

// ─── Rich text helpers ───────────────────────────────────────────────────────

TextSpan _runs(dynamic runs, {TextStyle base = const TextStyle(fontSize: 14, color: XColors.textBody, height: 1.55)}) {
  final list = runs is List ? runs : const [];
  return TextSpan(
    style: base,
    children: list.whereType<Map>().map((r) => TextSpan(
          text: '${r['t'] ?? ''}',
          style: r['b'] == true ? const TextStyle(fontWeight: FontWeight.w700, color: XColors.text) : null,
        )).toList(),
  );
}

Widget _block(Map b) {
  switch (b['type']) {
    case 'h':
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        child: Text('${b['text']}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: XColors.text)),
      );
    case 'list':
      final items = (b['items'] as List?) ?? const [];
      final ordered = b['ordered'] == true;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          children: List.generate(items.length, (i) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: ordered
                          ? Text('${i + 1}.', style: const TextStyle(fontSize: 14, color: XColors.primary, fontWeight: FontWeight.w700))
                          : const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: CircleAvatar(radius: 3, backgroundColor: XColors.secondary),
                            ),
                    ),
                    Expanded(child: Text.rich(_runs(items[i]))),
                  ],
                ),
              )),
        ),
      );
    case 'table':
      final rows = ((b['rows'] as List?) ?? const []).whereType<List>().toList();
      if (rows.isEmpty) return const SizedBox.shrink();
      final head = rows.first.map((e) => '$e').toList();
      // Each row as a card: "Header: value" pairs (readable on a phone)
      return Column(
        children: rows.skip(1).map((r) {
          final cells = r.map((e) => '$e').toList();
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF7FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFEEE7FB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(cells.length, (i) => Padding(
                    padding: EdgeInsets.only(bottom: i == cells.length - 1 ? 0 : 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (i < head.length && i > 0)
                          Text(head[i].toUpperCase(),
                              style: const TextStyle(fontSize: 10.5, letterSpacing: .6, color: XColors.muted, fontWeight: FontWeight.w700)),
                        Text(cells[i],
                            style: TextStyle(
                              fontSize: i == 0 ? 14.5 : 13.5,
                              fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w400,
                              color: i == 0 ? XColors.text : XColors.textBody,
                              height: 1.45,
                            )),
                      ],
                    ),
                  )),
            ),
          );
        }).toList(),
      );
    default:
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text.rich(_runs(b['runs'])),
      );
  }
}

// ─── Policy screen (privacy / terms / returns) ───────────────────────────────

class PolicyScreen extends StatelessWidget {
  final String page; // privacy | terms | returns
  const PolicyScreen({super.key, required this.page});

  String get _fallbackTitle => switch (page) {
        'privacy' => 'Privacy Policy',
        'terms' => 'Terms of Use',
        _ => 'Cancellation & Returns',
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: XColors.bg,
        appBar: _appBar(context, _fallbackTitle),
        body: _Loader(page: page, builder: (d) => _PolicyBody(data: d)),
      );
}

class _PolicyBody extends StatefulWidget {
  final Map<String, dynamic> data;
  const _PolicyBody({required this.data});

  @override
  State<_PolicyBody> createState() => _PolicyBodyState();
}

class _PolicyBodyState extends State<_PolicyBody> {
  final _keys = <GlobalKey>[];
  final Set<int> _open = {0};

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final sections = ((d['sections'] as List?) ?? const []).whereType<Map>().toList();
    while (_keys.length < sections.length) {
      _keys.add(GlobalKey());
    }
    final meta = ((d['meta'] as List?) ?? const []).map((e) => '$e').toList();
    final intro = ((d['intro'] as List?) ?? const []).whereType<Map>().toList();
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          margin: const EdgeInsets.only(bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${d['title'] ?? ''}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: XColors.text)),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: meta
                      .map((m) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: XColors.primarySoft, borderRadius: BorderRadius.circular(20)),
                            child: Text(m, style: const TextStyle(fontSize: 11.5, color: XColors.primary, fontWeight: FontWeight.w600)),
                          ))
                      .toList(),
                ),
              ],
              if (intro.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...intro.map(_block),
              ],
            ],
          ),
        ),
        // Contents (jump to a section)
        if (sections.length > 2)
          Container(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: sections.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(_short('${sections[i]['title']}'), style: const TextStyle(fontSize: 12.5)),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: XColors.border),
                  onPressed: () {
                    setState(() => _open.add(i));
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final c = _keys[i].currentContext;
                      if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
                    });
                  },
                ),
              ),
            ),
          ),
        // Sections as expandable cards
        ...List.generate(sections.length, (i) {
          final s = sections[i];
          final blocks = ((s['blocks'] as List?) ?? const []).whereType<Map>().toList();
          final open = _open.contains(i);
          return Container(
            key: _keys[i],
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 6),
            child: Column(
              children: [
                InkWell(
                  onTap: () => setState(() => open ? _open.remove(i) : _open.add(i)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${s['title']}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: XColors.text)),
                        ),
                        AnimatedRotation(
                          turns: open ? .5 : 0,
                          duration: const Duration(milliseconds: 180),
                          child: const Icon(Icons.keyboard_arrow_down_rounded, color: XColors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
                if (open)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: blocks.map(_block).toList()),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }

  String _short(String t) => t.replaceFirst(RegExp(r'^\d+\.\s*'), '').split(' – ').first.split(' & ').first;
}

// ─── FAQ ─────────────────────────────────────────────────────────────────────

class FaqScreen extends StatelessWidget {
  final String? group;
  const FaqScreen({super.key, this.group});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: XColors.bg,
        appBar: _appBar(context, 'FAQs'),
        body: _Loader(
          page: 'faq',
          builder: (d) {
            var groups = ((d['groups'] as List?) ?? const []).whereType<Map>().toList();
            if (group != null) {
              final g = groups.where((e) => e['id'] == group).toList();
              if (g.isNotEmpty) groups = [...g, ...groups.where((e) => e['id'] != group)];
            }
            return ListView(
              padding: EdgeInsets.zero,
              children: groups.map((g) => _FaqGroup(group: g)).toList(),
            );
          },
        ),
      );
}

class _FaqGroup extends StatelessWidget {
  final Map group;
  const _FaqGroup({required this.group});

  @override
  Widget build(BuildContext context) {
    final items = ((group['items'] as List?) ?? const []).whereType<Map>().toList();
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text('${group['title']}',
                style: const TextStyle(fontSize: 13, letterSpacing: .4, fontWeight: FontWeight.w800, color: XColors.primary)),
          ),
          ...items.map((it) => Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  iconColor: XColors.primary,
                  collapsedIconColor: XColors.muted,
                  title: Text('${it['q']}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: XColors.text)),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${it['a']}', style: const TextStyle(fontSize: 13.5, color: XColors.textBody, height: 1.5)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// ─── Help Center ─────────────────────────────────────────────────────────────

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  IconData _icon(String id) => switch (id) {
        'orders' => Icons.inventory_2_outlined,
        'returns' => Icons.assignment_return_outlined,
        'payments' => Icons.credit_card_rounded,
        'account' => Icons.person_outline_rounded,
        'privacy' => Icons.shield_outlined,
        _ => Icons.description_outlined,
      };

  void _topic(BuildContext context, String action) {
    if (action == 'orders') {
      context.push('/orderList');
    } else if (action.startsWith('faq:')) {
      context.push('/dynamicRoute', extra: () => FaqScreen(group: action.substring(4)));
    } else {
      openContentPage(context, action);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: XColors.bg,
        appBar: _appBar(context, 'Help Center'),
        body: _Loader(
          page: 'help',
          builder: (d) {
            final c = Map<String, dynamic>.from((d['contact'] as Map?) ?? const {});
            final topics = ((d['topics'] as List?) ?? const []).whereType<Map>().toList();
            final faq = ((d['faq'] as List?) ?? const []).whereType<Map>().toList();
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [XColors.primary, XColors.secondary]),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('How can we help you?',
                          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Text('Find answers fast or reach our support team.',
                          style: TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 2.3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: topics
                        .map((t) => InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _topic(context, '${t['action']}'),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  border: Border.all(color: XColors.border),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36, height: 36,
                                      decoration: BoxDecoration(color: XColors.primarySoft, borderRadius: BorderRadius.circular(10)),
                                      child: Icon(_icon('${t['id']}'), color: XColors.primary, size: 19),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text('${t['title']}',
                                          maxLines: 2,
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: XColors.text)),
                                    ),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                if (faq.isNotEmpty) ...[
                  ...faq.map((g) => _FaqGroup(group: g)),
                  Container(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      title: const Text('See all FAQs', style: TextStyle(fontWeight: FontWeight.w600, color: XColors.primary)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: XColors.primary),
                      onTap: () => openContentPage(context, 'faq'),
                    ),
                  ),
                ],
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Contact us', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: XColors.text)),
                      const SizedBox(height: 4),
                      const Text('Keep your order ID handy so we can help you faster.',
                          style: TextStyle(fontSize: 12.5, color: XColors.muted)),
                      const SizedBox(height: 6),
                      if ((c['tel'] ?? '').toString().isNotEmpty)
                        _ContactTile(
                          icon: Icons.call_outlined,
                          title: 'Call us',
                          value: '${c['phone']}',
                          onTap: () => launchUrl(Uri.parse('tel:${c['tel']}')),
                        ),
                      if ((c['email'] ?? '').toString().isNotEmpty)
                        _ContactTile(
                          icon: Icons.mail_outline_rounded,
                          title: 'Email us',
                          value: '${c['email']}',
                          onTap: () => launchUrl(Uri.parse('mailto:${c['email']}')),
                        ),
                      if ((c['address'] ?? '').toString().isNotEmpty)
                        _ContactTile(icon: Icons.location_on_outlined, title: 'Visit us', value: '${c['address']}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            );
          },
        ),
      );
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onTap;
  const _ContactTile({required this.icon, required this.title, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: XColors.primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 12.5, color: XColors.muted)),
                    const SizedBox(height: 2),
                    Text(value, style: const TextStyle(fontSize: 14, color: XColors.text, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              if (onTap != null) const Icon(Icons.chevron_right_rounded, color: XColors.faint),
            ],
          ),
        ),
      );
}

/// Kept for screens that still want the website version.
Future<void> openContentOnWeb(BuildContext context, String url) => openWebPage(context, url);
