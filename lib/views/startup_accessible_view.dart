import 'package:material_ui/material_ui.dart';

import '../viewmodels/onboarding_view_model.dart';
import 'startup_artboard.dart';

class StartupAccessibleView extends StatelessWidget {
  const StartupAccessibleView({
    super.key,
    required this.viewModel,
    required this.onComplete,
  });

  final VoidCallback onComplete;
  final OnboardingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final (title, text, icon, tint) = switch (viewModel.step) {
      OnboardingStep.cycle => (
        'Deine private Zyklus-App',
        'Mit Regelmässig erfasst du deine Periode und beobachtest, wie du dich im Laufe deines Zyklus fühlst.',
        Icons.spa_outlined,
        const Color(0xFFF7E6D8),
      ),
      OnboardingStep.privacy => (
        'Deine Daten bleiben bei dir',
        'Regelmässig speichert deine Einträge lokal auf deinem Handy. Dort sind deine Zyklusdaten immer verschlüsselt.',
        Icons.lock_outline,
        const Color(0xFFECE7F3),
      ),
      OnboardingStep.transfer => (
        'Neues Handy? Dein Zyklus zieht mit.',
        'Mit einem Multilayer-QR-Code kannst du deine Daten später auf ein neues Handy übertragen.',
        Icons.qr_code_2,
        const Color(0xFFF7E6D8),
      ),
    };
    return PopScope(
      canPop: viewModel.step == OnboardingStep.cycle,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.back();
      },
      child: Scaffold(
        backgroundColor: startupPaper,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        Row(
                          children: [
                            if (viewModel.step != OnboardingStep.cycle)
                              IconButton(
                                key: const ValueKey('startup-back'),
                                tooltip: 'Zurück',
                                onPressed: viewModel.back,
                                icon: const Icon(Icons.arrow_back),
                              ),
                            const Spacer(),
                            Text(
                              'Schritt ${viewModel.stepNumber} von ${viewModel.stepCount}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: SizedBox(
                            height: viewModel.isLastStep ? 130 : 185,
                            child: Icon(icon, size: 64),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Bricolage Grotesque',
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(text, style: const TextStyle(fontSize: 16)),
                        if (viewModel.isLastStep) ...[
                          const SizedBox(height: 16),
                          const Text('1. Code auf dem alten Handy anzeigen.'),
                          const Text('2. Mit dem neuen Handy scannen.'),
                          const Text('3. Übernahme der Daten bestätigen.'),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const ValueKey('startup-next'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 54),
                          backgroundColor: const Color(0xFF231710),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: viewModel.isLastStep
                            ? onComplete
                            : viewModel.next,
                        child: Text(viewModel.buttonLabel),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
