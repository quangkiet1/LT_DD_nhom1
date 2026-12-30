import 'package:material_ui/material_ui.dart';

import '../models/fridge.dart';

Future<double?> askInventoryQuantity(
  BuildContext context, {
  required String title,
  required String name,
  required String unit,
  String confirmLabel = 'Lưu',
  num? initial,
}) => showDialog<double>(
  context: context,
  builder: (_) => _QuantityDialog(
    title: title,
    name: name,
    unit: unit,
    confirmLabel: confirmLabel,
    initial: initial,
  ),
);

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({
    required this.title,
    required this.name,
    required this.unit,
    required this.confirmLabel,
    this.initial,
  });
  final String title, name, unit, confirmLabel;
  final num? initial;
  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  final _form = GlobalKey<FormState>();
  late final _quantity = TextEditingController(
    text: widget.initial == null ? '' : formatFridgeQuantity(widget.initial!),
  );
  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.name),
          TextFormField(
            key: const ValueKey('inventory.quantity'),
            controller: _quantity,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Số lượng (${widget.unit})'),
            validator: (value) => parseInventoryQuantity(value ?? '') == null
                ? 'Nhập số > 0, tối đa 99999999.99 và 2 số lẻ.'
                : null,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      TextButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, parseInventoryQuantity(_quantity.text));
          }
        },
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}
