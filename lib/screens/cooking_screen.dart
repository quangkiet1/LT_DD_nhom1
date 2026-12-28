import 'package:material_ui/material_ui.dart';

import '../models/recipe.dart';

class CookingScreen extends StatefulWidget {
  const CookingScreen({
    required this.recipe,
    super.key,
  });

  final Recipe recipe;

  @override
  State<CookingScreen> createState() => _CookingScreenState();
}

class _CookingScreenState extends State<CookingScreen> {
  int currentStep = 0;

  @override
  Widget build(BuildContext context) {
    final steps = widget.recipe.steps;

    if (steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.recipe.name)),
        body: const Center(
          child: Text('Món này chưa có hướng dẫn nấu.'),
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
              LinearProgressIndicator(
                value: (currentStep + 1) / steps.length,
              ),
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
                              'Bạn đã xem hết các bước nấu. '
                              'Nguyên liệu trong tủ lạnh chưa được trừ.',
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
            ],
          ),
        ),
      ),
    );
  }
}