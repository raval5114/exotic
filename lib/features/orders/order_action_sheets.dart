import 'package:exotic/core/ui/xui.dart';
import 'package:flutter/material.dart';

class ReasonSheetResult {
  final String reason;
  final String comment;
  final String type; // refund | replacement (returns only)
  const ReasonSheetResult(this.reason, this.comment, [this.type = 'refund']);
}

const kCancelReasons = [
  'Ordered by mistake',
  'Found a better price elsewhere',
  'Delivery is taking too long',
  'Want to change the delivery address',
  'Want to change payment method',
  'Item no longer needed',
  'Other',
];

const kReturnReasons = [
  'Received a damaged item',
  'Received a wrong item',
  'Item is defective / not working',
  'Quality not as expected',
  'Size or fit issue',
  'Missing parts or accessories',
  'Other',
];

/// Reason picker used for cancellation and return requests.
Future<ReasonSheetResult?> showReasonSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required List<String> reasons,
  required String confirmLabel,
  bool askType = false,
  bool replaceable = false,
  Color confirmColor = XColors.primary,
}) {
  return showModalBottomSheet<ReasonSheetResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (_) => _ReasonSheet(
      title: title,
      subtitle: subtitle,
      reasons: reasons,
      confirmLabel: confirmLabel,
      askType: askType,
      replaceable: replaceable,
      confirmColor: confirmColor,
    ),
  );
}

class _ReasonSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<String> reasons;
  final String confirmLabel;
  final bool askType;
  final bool replaceable;
  final Color confirmColor;
  const _ReasonSheet({
    required this.title,
    required this.subtitle,
    required this.reasons,
    required this.confirmLabel,
    required this.askType,
    required this.replaceable,
    required this.confirmColor,
  });

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  String? _reason;
  String _type = 'refund';
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  bool get _valid => _reason != null && (_reason != 'Other' || _comment.text.trim().length >= 3);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(XSpace.lg, XSpace.md, XSpace.lg, XSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: XColors.border, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: XSpace.lg),
                Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: XColors.text)),
                const SizedBox(height: 4),
                Text(widget.subtitle, style: const TextStyle(fontSize: 13, color: XColors.muted, height: 1.35)),
                if (widget.askType && widget.replaceable) ...[
                  const SizedBox(height: XSpace.lg),
                  const Text('What would you like?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: XSpace.sm),
                  Row(
                    children: [
                      _typeChip('refund', 'Refund'),
                      const SizedBox(width: XSpace.sm),
                      _typeChip('replacement', 'Replacement'),
                    ],
                  ),
                ],
                const SizedBox(height: XSpace.lg),
                const Text('Reason', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: XSpace.xs),
                ...widget.reasons.map((r) => InkWell(
                      onTap: () => setState(() => _reason = r),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            XRadio(selected: _reason == r),
                            const SizedBox(width: XSpace.md),
                            Expanded(child: Text(r, style: const TextStyle(fontSize: 14, color: XColors.textBody))),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: XSpace.sm),
                TextField(
                  controller: _comment,
                  onChanged: (_) => setState(() {}),
                  maxLines: 3,
                  maxLength: 300,
                  decoration: InputDecoration(
                    hintText: _reason == 'Other' ? 'Tell us more (required)' : 'Additional comments (optional)',
                    hintStyle: const TextStyle(color: XColors.faint, fontSize: 13),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: XColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: XColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: XSpace.sm),
                SizedBox(
                  width: double.infinity,
                  child: XPrimaryButton(
                    label: widget.confirmLabel,
                    color: widget.confirmColor,
                    onPressed: _valid
                        ? () => Navigator.pop(context, ReasonSheetResult(_reason!, _comment.text.trim(), _type))
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String key, String label) {
    final sel = _type == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _type = key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? XColors.primarySoft : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: sel ? XColors.primary : XColors.border),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: sel ? XColors.primary : XColors.textBody, fontSize: 14)),
        ),
      ),
    );
  }
}
