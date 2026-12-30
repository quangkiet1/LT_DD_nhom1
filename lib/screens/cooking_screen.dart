import 'package:material_ui/material_ui.dart';

import '../models/recipe.dart';
import '../services/personal_services.dart';
import 'cooking_confirmation_screen.dart';

class CookingScreen extends StatefulWidget {
  const CookingScreen({required this.recipe, this.personal, super.key});

  final Recipe recipe;
  final PersonalServices? personal;

  @override
  State<CookingScreen> createState() => _CookingScreenState();
}

class _CookingScreenState extends State<CookingScreen> {
  int currentStep = 0;

  Widget _cookedButton() => FilledButton.icon(
    onPressed: () => Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CookingConfirmationScreen(
          personal: widget.personal!,
          recipeId: widget.recipe.id,
          recipeName: widget.recipe.name,
        ),
      ),
    ),
    icon: const Icon(Icons.check),
    label: const Text('Đã nấu'),
  );

  @override
  Widget build(BuildContext context) {
    final steps = widget.recipe.steps;

    if (steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.recipe.name)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Món này chưa có hướng dẫn nấu.'),
              if (widget.personal != null) _cookedButton(),
            ],
          ),
        ),
      );
    }

    final isLastStep = currentStep == steps.length - 1;

    return Scaffold(
      appBar: AppBar(title: Text(widget.recipe.name)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bước ${currentStep + 1}/${steps.length}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: (currentStep + 1) / steps.length),
              Expanded(
                child: Center(
                  child: Text(
                    steps[currentStep],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: currentStep == 0
                        ? null
                        : () {
                            setState(() {
                              currentStep--;
                            });
                          },
                    child: const Text('Quay lại'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (!isLastStep) {
                          setState(() {
                            currentStep++;
                          });
                          return;
                        }

                        showDialog<void>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Đã xem hết hướng dẫn'),
                            content: const Text(
                              'Việc xem hết hướng dẫn không tự xác nhận đã nấu. '
                              'Dùng nút Đã nấu để gửi xác nhận.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.of(dialogContext).pop();
                                },
                                child: const Text('Đóng'),
                              ),
                            ],
                          ),
                        );
                      },
                      child: Text(
                        isLastStep ? 'Kết thúc hướng dẫn' : 'Bước tiếp',
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.personal != null) ...[
                const SizedBox(height: 12),
                _cookedButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
