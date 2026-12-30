import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/fridge.dart';
import '../models/shopping.dart';
import '../services/personal_services.dart';
import '../services/shopping_api.dart';
import '../services/shopping_controller.dart';
import '../widgets/inventory_quantity_dialog.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({
    this.controller,
    this.repository,
    this.changes,
    super.key,
  }) : assert(controller != null || repository != null);
  final ShoppingController? controller;
  final ShoppingRepository? repository;
  final InventoryChanges? changes;
  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  late final _controller =
      widget.controller ?? ShoppingController(repository: widget.repository!);
  late int _revision;
  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _revision = widget.changes?.shoppingRevision ?? 0;
    widget.changes?.addListener(_shoppingChanged);
    unawaited(_controller.load());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _shoppingChanged() {
    final revision = widget.changes!.shoppingRevision;
    if (revision == _revision) return;
    _revision = revision;
    if (!_controller.saving) unawaited(_controller.load());
  }

  @override
  void dispose() {
    widget.changes?.removeListener(_shoppingChanged);
    _controller.removeListener(_changed);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _edit(ShoppingItem item) async {
    final quantity = await askInventoryQuantity(
      context,
      title: 'Sửa số cần mua',
      name: item.name,
      unit: item.unit,
      initial: item.quantity,
    );
    if (quantity == null || !mounted) return;
    final acknowledged = await _controller.update(item.ingredientId, quantity);
    _message(
      acknowledged
          ? 'Đã lưu danh sách đi chợ.'
          : _controller.actionError ?? 'Chưa xác nhận lưu thành công.',
    );
  }

  Future<void> _delete(ShoppingItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa mục đi chợ?'),
        content: Text(item.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final acknowledged = await _controller.remove(item.ingredientId);
    _message(
      acknowledged
          ? 'Đã xóa mục đi chợ.'
          : _controller.actionError ?? 'Chưa xác nhận xóa thành công.',
    );
  }

  Future<void> _bought(ShoppingItem item) async {
    // Intentionally blank: a planned amount is never silently treated as purchased.
    final quantity = await askInventoryQuantity(
      context,
      title: 'Nhập số lượng thực mua',
      name: item.name,
      unit: item.unit,
      confirmLabel: 'Xác nhận mua',
    );
    if (quantity == null || !mounted) return;
    final receipt = await _controller.bought(item.ingredientId, quantity);
    if (receipt == null) {
      _message(_controller.actionError ?? 'Chưa nhận được xác nhận mua.');
      return;
    }
    _message(
      'Đã mua ${formatFridgeQuantity(receipt.purchasedQuantity)} ${item.unit}. Tồn kho đã được máy chủ cập nhật.',
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Cần mua',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Tải lại đi chợ',
              onPressed: _controller.saving ? null : _controller.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
      if (_controller.saving) const LinearProgressIndicator(),
      Expanded(
        child: switch (_controller.phase) {
          ShoppingPhase.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          ShoppingPhase.error => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_controller.error ?? 'Chưa tải được danh sách.'),
                TextButton(
                  onPressed: _controller.saving ? null : _controller.load,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
          ShoppingPhase.ready when _controller.items.isEmpty => const Center(
            child: Text('Danh sách đi chợ đang trống.'),
          ),
          ShoppingPhase.ready => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final item in _controller.items)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Cần mua: ${formatFridgeQuantity(item.quantity)} ${item.unit}',
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: _controller.saving
                                  ? null
                                  : () => _edit(item),
                              child: const Text('Sửa'),
                            ),
                            TextButton(
                              onPressed: _controller.saving
                                  ? null
                                  : () => _delete(item),
                              child: const Text('Xóa'),
                            ),
                            FilledButton(
                              onPressed: _controller.saving
                                  ? null
                                  : () => _bought(item),
                              child: const Text('Đã mua'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        },
      ),
    ],
  );
}
