import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/fridge.dart';
import '../services/fridge_controller.dart';
import '../services/fridge_repository.dart';
import '../services/personal_services.dart';

class FridgeScreen extends StatefulWidget {
  const FridgeScreen({
    this.controller,
    this.repository,
    this.changes,
    super.key,
  });
  final FridgeController? controller;
  final FridgeRepository? repository;
  final InventoryChanges? changes;
  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  late final FridgeController _controller;
  late int _stockRevision;
  @override
  void initState() {
    super.initState();
    _controller =
        widget.controller ?? FridgeController(repository: widget.repository);
    _controller.addListener(_changed);
    _stockRevision = widget.changes?.stockRevision ?? 0;
    widget.changes?.addListener(_stockChanged);
    unawaited(_controller.load());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _stockChanged() {
    final revision = widget.changes!.stockRevision;
    if (revision == _stockRevision) return;
    _stockRevision = revision;
    if (!_controller.saving) unawaited(_controller.load());
  }

  @override
  void dispose() {
    widget.changes?.removeListener(_stockChanged);
    _controller.removeListener(_changed);
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  Future<void> _edit([FridgeItem? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _FridgeEditor(controller: _controller, item: item),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _controller.phase == FridgePhase.error
              ? 'Đã lưu nhưng chưa tải lại được tồn kho. Bấm Thử lại.'
              : 'Đã lưu tủ lạnh.',
        ),
      ),
    );
  }

  Future<void> _delete(FridgeItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa nguyên liệu?'),
        content: Text('Xóa ${item.name} khỏi tủ lạnh?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final acknowledged = await _controller.remove(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          acknowledged
              ? (_controller.phase == FridgePhase.error
                    ? 'Đã xóa nhưng chưa tải lại được tồn kho.'
                    : 'Đã xóa khỏi tủ lạnh.')
              : _controller.actionError ?? 'Chưa xác nhận xóa thành công.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled =
        _controller.connected &&
        !_controller.saving &&
        _controller.phase == FridgePhase.ready;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Tồn trong tủ lạnh',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Tải lại tồn kho',
                onPressed: _controller.connected && !_controller.saving
                    ? _controller.load
                    : null,
                icon: const Icon(Icons.refresh),
              ),
              FilledButton(
                key: const ValueKey('fridge.add'),
                onPressed: enabled ? () => _edit() : null,
                child: const Text('Thêm nguyên liệu'),
              ),
            ],
          ),
        ),
        if (_controller.saving) const LinearProgressIndicator(),
        Expanded(
          child: switch (_controller.phase) {
            FridgePhase.notConnected => const Center(
              child: Text('Tủ lạnh chưa được kết nối với dịch vụ.'),
            ),
            FridgePhase.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            FridgePhase.error => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _controller.error ?? 'Chưa tải được tồn kho.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: _controller.saving ? null : _controller.load,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
            FridgePhase.ready when _controller.items.isEmpty => const Center(
              child: Text('Tủ lạnh đang trống.'),
            ),
            FridgePhase.ready => ListView(
              children: [
                for (final item in _controller.items)
                  Card(
                    child: ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        '${formatFridgeQuantity(item.quantity)} ${item.unit}\nHạn dùng: ${item.expiresOn == null ? 'Chưa đặt' : formatApiDate(item.expiresOn!)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Sửa ${item.name}',
                            onPressed: enabled ? () => _edit(item) : null,
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Xóa ${item.name}',
                            onPressed: enabled ? () => _delete(item) : null,
                            icon: const Icon(Icons.delete_outline),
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
}

class _FridgeEditor extends StatefulWidget {
  const _FridgeEditor({required this.controller, this.item});
  final FridgeController controller;
  final FridgeItem? item;
  @override
  State<_FridgeEditor> createState() => _FridgeEditorState();
}

class _FridgeEditorState extends State<_FridgeEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _quantity;
  Future<List<FridgeIngredient>>? _catalog;
  FridgeIngredient? _ingredient;
  DateTime? _date;
  String? _error;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _quantity = TextEditingController(
      text: widget.item == null
          ? ''
          : formatFridgeQuantity(widget.item!.quantity),
    );
    _date = widget.item?.expiresOn;
    if (widget.item == null) _catalog = widget.controller.loadCatalog();
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final id = widget.item?.ingredientId ?? _ingredient?.id;
    if (id == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final acknowledged = await widget.controller.save(
      FridgeItemDraft(
        ingredientId: id,
        quantity: parseInventoryQuantity(_quantity.text)!,
        expiresOn: _date,
      ),
      itemId: widget.item?.id,
    );
    if (!mounted) return;
    if (acknowledged) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error =
            widget.controller.actionError ?? 'Chưa xác nhận lưu thành công.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.item == null ? 'Thêm nguyên liệu' : 'Sửa tồn kho'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.item != null)
                  Text('${widget.item!.name} (${widget.item!.unit})')
                else
                  FutureBuilder<List<FridgeIngredient>>(
                    future: _catalog,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Column(
                          children: [
                            const Text('Chưa tải được danh mục nguyên liệu.'),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _catalog = widget.controller.loadCatalog();
                                });
                              },
                              child: const Text('Thử lại'),
                            ),
                          ],
                        );
                      }
                      final choices = snapshot.data!;
                      if (choices.isEmpty) {
                        return const Text(
                          'Danh mục nguyên liệu chưa có dữ liệu.',
                        );
                      }
                      return DropdownButtonFormField<FridgeIngredient>(
                        key: const ValueKey('fridge.ingredient'),
                        initialValue: _ingredient,
                        decoration: const InputDecoration(
                          labelText: 'Nguyên liệu',
                        ),
                        isExpanded: true,
                        items: [
                          for (final ingredient in choices)
                            DropdownMenuItem(
                              value: ingredient,
                              child: Text(ingredient.name),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _ingredient = value),
                      );
                    },
                  ),
                if (_ingredient != null) Text('Đơn vị: ${_ingredient!.unit}'),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('fridge.quantity'),
                  controller: _quantity,
                  enabled: !_saving,
                  decoration: const InputDecoration(labelText: 'Số lượng'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) =>
                      parseInventoryQuantity(value ?? '') == null
                      ? 'Nhập số > 0, tối đa 99999999.99 và 2 số lẻ.'
                      : null,
                ),
                TextButton(
                  onPressed: _saving ? null : _pickDate,
                  child: Text(
                    _date == null
                        ? 'Chọn hạn dùng (không bắt buộc)'
                        : 'Hạn dùng: ${formatApiDate(_date!)}',
                  ),
                ),
                if (_date != null)
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _date = null),
                    child: const Text('Bỏ hạn dùng'),
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Hủy'),
        ),
        TextButton(
          key: const ValueKey('fridge.save'),
          onPressed: !_saving && (widget.item != null || _ingredient != null)
              ? _save
              : null,
          child: Text(_saving ? 'Đang lưu…' : 'Lưu'),
        ),
      ],
    ),
  );
}
