import 'package:material_ui/material_ui.dart';

import '../viewmodels/startup_view_model.dart';
import '../viewmodels/onboarding_view_model.dart';
import '../repositories/tracking_repository.dart';
import 'main_view.dart';
import 'startup_accessible_view.dart';
import 'startup_artboard.dart';

/// Keeps startup state for this app session, including background/resume.
class StartupView extends StatefulWidget {
  const StartupView({
    super.key,
    this.trackingRepository,
    this.animateOnboarding = true,
  });

  final TrackingRepository? trackingRepository;
  final bool animateOnboarding;

  @override
  State<StartupView> createState() => _StartupViewState();
}

class _StartupViewState extends State<StartupView> {
  final _viewModel = StartupViewModel();
  final _onboardingViewModel = OnboardingViewModel();
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _viewModel.start();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _onboardingViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_viewModel, _onboardingViewModel]),
    builder: (context, child) {
      if (_completed || _onboardingViewModel.isComplete) {
        return MainView(
          trackingRepository: widget.trackingRepository,
          animateRecording: true,
        );
      }
      final fallback = _viewModel.isReady
          ? StartupAccessibleView(viewModel: _onboardingViewModel)
          : const Scaffold(
              key: ValueKey('startup-splash'),
              backgroundColor: startupPaper,
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Regelmässig',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Bricolage Grotesque',
                      fontSize: 42,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
      final media = MediaQuery.of(context);
      if (!widget.animateOnboarding ||
          media.accessibleNavigation ||
          media.disableAnimations ||
          media.textScaler.scale(16) > 19) {
        return fallback;
      }
      return StartupArtboard(
        onComplete: () => setState(() => _completed = true),
        fallback: fallback,
        allowAnimationStart: !_viewModel.isReady,
      );
    },
  );
}
