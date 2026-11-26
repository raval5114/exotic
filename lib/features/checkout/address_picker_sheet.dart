import 'package:exotic/core/ui/xui.dart';
import 'package:exotic/data/domains/address/addresses_domain.dart';
import 'package:exotic/data/models/address_model.dart';
import 'package:exotic/data/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Bottom sheet: pick a delivery address (with add / edit).
/// Returns the selected address id, or null when dismissed.
Future<int?> showAddressPicker(BuildContext context, {int? selectedId}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => _AddressPicker(selectedId: selectedId),
  );
}

class _AddressPicker extends StatefulWidget {
  final int? selectedId;
  const _AddressPicker({this.selectedId});

  @override
  State<_AddressPicker> createState() => _AddressPickerState();
}

class _AddressPickerState extends State<_AddressPicker> {
  List<Address> _list = [];
  bool _loading = true;
  String? _error;
  int? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selectedId;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final cId = context.read<UserProvider>().user?.customerId ?? 0;
    final res = await AddressesDomain().getAddress(cId);
    if (!mounted) return;
    if (res['status'] == true && res['data'] is List) {
      _list = (res['data'] as List)
          .whereType<Map>()
          .map((e) => Address.fromJson(e.cast<String, dynamic>()))
          .toList();
      _selected ??= _list.isNotEmpty ? _list.first.caId : null;
    } else {
      _error = 'Could not load your addresses';
    }
    setState(() => _loading = false);
  }

  Future<void> _addNew() async {
    await context.push('/addAddress');
    if (!mounted) return;
    final before = _list.map((e) => e.caId).toSet();
    await _load();
    final added = _list.where((a) => !before.contains(a.caId)).toList();
    if (added.isNotEmpty && mounted) {
      Navigator.of(context).pop(added.first.caId);
    }
  }

  Future<void> _edit(Address a) async {
    await context.push('/updateAddress', extra: a);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.85;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: XColors.border, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.md, XSpace.sm, XSpace.sm),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Select delivery address',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: XColors.text),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: XColors.muted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: _addNew,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: XSpace.lg, vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: XColors.divider),
                    bottom: BorderSide(color: XColors.divider),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.add_rounded, color: XColors.primary),
                    SizedBox(width: XSpace.md),
                    Text(
                      'Add a new address',
                      style: TextStyle(color: XColors.primary, fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            Flexible(child: _body()),
            Padding(
              padding: const EdgeInsets.all(XSpace.lg),
              child: SizedBox(
                width: double.infinity,
                child: XPrimaryButton(
                  label: 'Deliver here',
                  onPressed: _selected == null ? null : () => Navigator.of(context).pop(_selected),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.all(XSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            2,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: XSpace.md),
              child: XSkeleton(height: 86, radius: 10),
            ),
          ),
        ),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(XSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: XColors.muted)),
            TextButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (_list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(XSpace.xl),
        child: Text(
          'You have no saved addresses yet.\nAdd one to continue.',
          textAlign: TextAlign.center,
          style: TextStyle(color: XColors.muted, height: 1.4),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: XSpace.sm),
      itemCount: _list.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 56, color: XColors.divider),
      itemBuilder: (_, i) {
        final a = _list[i];
        final selected = a.caId == _selected;
        final line = [a.caAddress1, a.caAddress2, a.caLocality, a.caCity]
            .where((e) => (e ?? '').trim().isNotEmpty)
            .join(', ');
        return InkWell(
          onTap: () => setState(() => _selected = a.caId),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(XSpace.sm, XSpace.md, XSpace.lg, XSpace.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(XSpace.sm, 12, XSpace.md, 0),
                  child: XRadio(selected: selected),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              a.caName ?? '',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: XColors.text),
                            ),
                          ),
                          const SizedBox(width: XSpace.sm),
                          XTag((a.caBadge ?? 'Home').toUpperCase(),
                              color: XColors.muted, bg: XColors.divider),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$line, ${a.caState ?? ''} - ${a.caPincode ?? ''}',
                        style: const TextStyle(fontSize: 13, color: XColors.textBody, height: 1.35),
                      ),
                      const SizedBox(height: 4),
                      Text(a.caMobileNo ?? '', style: const TextStyle(fontSize: 13, color: XColors.textBody)),
                      if (selected)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 32),
                              foregroundColor: XColors.primary,
                            ),
                            onPressed: () => _edit(a),
                            child: const Text('Edit', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
