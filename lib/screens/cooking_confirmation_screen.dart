import 'package:material_ui/material_ui.dart';

import '../models/fridge.dart';
import '../services/cooking_controller.dart';
import '../services/personal_services.dart';
import '../widgets/personal_feature_gate.dart';

class CookingConfirmationScreen extends StatelessWidget {
  const CookingConfirmationScreen({
    required this.personal,
    required this.recipeId,
    required this.recipeName,
    super.key,
  });
  final PersonalServices personal;
  final String recipeId;
  final String recipeName;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Xác nhận đã nấu')),
    body: PersonalFeatureGate(
      auth: personal.auth,
      featureName: 'xác nhận đã nấu',
      child: _AuthenticatedConfirmation(
        personal: personal,
        recipeId: recipeId,
        recipeName: recipeName,
      ),
    ),
  );
}

class _AuthenticatedConfirmation extends StatelessWidget {
  const _AuthenticatedConfirmation({
    required this.personal,
    required this.recipeId,
    required this.recipeName,
  });
  final PersonalServices personal;
  final String recipeId;
  final String recipeName;
  @override
  Widget build(BuildContext context) => CookingConfirmationBody(
    controller: personal.cookingFor(recipeId),
    recipeName: recipeName,
  );
}

class CookingConfirmationBody extends StatefulWidget {
  const CookingConfirmationBody({
    required this.controller,
    required this.recipeName,
    super.key,
  });
  final CookingController controller;
  final String recipeName;
  @override
  State<CookingConfirmationBody> createState() =>
      _CookingConfirmationBodyState();
}

class _CookingConfirmationBodyState extends State<CookingConfirmationBody> {
  @override
  void initState() {
    super.initState();
    if (!widget.controller.loaded) widget.controller.load();
  }

  @override
  void didUpdateWidget(CookingConfirmationBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller &&
        !widget.controller.loaded) {
      widget.controller.load();
    }
  }

  Future<void> _confirm({bool newAttempt = false}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          newAttempt ? 'Xác nhận một lần nấu mới?' : 'Bạn đã nấu món này?',
        ),
        content: Text(
          newAttempt
              ? 'Một lần nấu mới sẽ tiếp tục trừ nguyên liệu theo công thức. Chỉ xác nhận nếu bạn vừa nấu thêm một lần.'
              : 'Máy chủ sẽ kiểm tra lại tủ lạnh và trừ nguyên liệu nếu đủ. Lần đang chờ sẽ được thử lại cùng mã xác nhận.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await widget.controller.confirm(newAttempt: newAttempt);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      if (c.loading) return const Center(child: CircularProgressIndicator());
      final receipt = c.receipt;
      return PopScope(
        canPop: !c.sending,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.recipeName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            if (receipt != null) ...[
              const Text('Máy chủ đã xác nhận nấu thành công.'),
              Text('Thời điểm: ${receipt.cookedAt.toLocal()}'),
              if (receipt.isReplay)
                const Text(
                  'Đã nhận lại kết quả lần nấu trước; không trừ tồn thêm.',
                ),
            ] else ...[
              const Text(
                'Chỉ xác nhận sau khi bạn đã nấu. Tồn kho chỉ được cập nhật khi máy chủ xác nhận thành công.',
              ),
              if (c.hasPending)
                const Text(
                  'Đang giữ lần xác nhận trước. Thử lại sẽ dùng cùng mã để tránh trừ tồn hai lần.',
                ),
            ],
            if (c.error != null) ...[
              const SizedBox(height: 16),
              Text(c.error!),
            ],
            if (c.warning != null) Text(c.warning!),
            if (c.warning != null && receipt != null)
              TextButton(
                onPressed: c.sending ? null : c.retrySaveReceipt,
                child: const Text('Thử lưu kết quả lại'),
              ),
            if (c.check != null) ...[
              const SizedBox(height: 16),
              Text(
                c.check!.hasIngredientData
                    ? 'Chưa nấu thành công. Nguyên liệu tại thời điểm xác nhận:'
                    : c.check!.message ??
                          'Công thức chưa có dữ liệu nguyên liệu hợp lệ.',
              ),
              for (final item in c.check!.ingredients)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name),
                        Text(
                          'Cần: ${formatFridgeQuantity(item.requiredQuantity)} ${item.unit}',
                        ),
                        Text(
                          'Có: ${formatFridgeQuantity(item.availableQuantity)} ${item.unit}',
                        ),
                        Text(
                          'Thiếu: ${formatFridgeQuantity(item.missingQuantity)} ${item.unit}',
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 20),
            if (!c.loaded)
              TextButton(onPressed: c.load, child: const Text('Thử lại')),
            if (c.loaded && receipt == null)
              FilledButton(
                key: const ValueKey('cooking.confirm'),
                onPressed: c.sending ? null : () => _confirm(),
                child: Text(
                  c.sending
                      ? 'Đang xác nhận…'
                      : c.hasPending
                      ? 'Thử lại'
                      : 'Xác nhận đã nấu',
                ),
              ),
            if (c.loaded && c.canStartNew)
              OutlinedButton(
                onPressed: c.sending ? null : () => _confirm(newAttempt: true),
                child: const Text('Xác nhận lần nấu mới'),
              ),
          ],
        ),
      );
    },
  );
}
