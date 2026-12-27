import 'package:flutter/foundation.dart';

enum OnboardingStep { cycle, privacy, transfer }

class OnboardingViewModel extends ChangeNotifier {
  OnboardingStep _step = OnboardingStep.cycle;

  OnboardingStep get step => _step;
  int get stepNumber => _step.index + 1;
  int get stepCount => OnboardingStep.values.length;
  bool get isLastStep => _step == OnboardingStep.transfer;
  String get buttonLabel => isLastStep ? 'Regelmässig starten' : 'Weiter';

  void next() {
    if (isLastStep) return;
    _step = OnboardingStep.values[_step.index + 1];
    notifyListeners();
  }

  void back() {
    if (_step == OnboardingStep.cycle) return;
    _step = OnboardingStep.values[_step.index - 1];
    notifyListeners();
  }
}
