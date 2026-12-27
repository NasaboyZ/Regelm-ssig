import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../viewmodels/startup_view_model.dart';
import '../viewmodels/onboarding_view_model.dart';
import '../repositories/tracking_repository.dart';
import 'main_view.dart';
import 'startup_accessible_view.dart';
import 'startup_artboard.dart';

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
  static const _completionKey = 'onboardingCompleted';
  late Future<bool> _completion;
  bool _saving = false;
  bool _logoFinished = false;

  Future<bool> _readCompletion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completionKey) ?? false;
  }

  Future<bool> _saveCompletion() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(_completionKey, true)) {
      throw StateError('Onboarding-Abschluss konnte nicht gespeichert werden.');
    }
    return true;
  }

  void _complete() {
    if (_saving) return;
    setState(() {
      _saving = true;
      _completion = _saveCompletion();
    });
  }

  @override
  void initState() {
    super.initState();
    _completion = _readCompletion();
    _viewModel.start();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _onboardingViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _completion,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => setState(() {
                _completion = _saving ? _saveCompletion() : _readCompletion();
              }),
              child: const Text(
                'Onboarding-Status erneut laden oder speichern',
              ),
            ),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) return _splash;
      if (_saving) return _mainView();
      if (snapshot.data == true) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _logoFinished
              ? _mainView()
              : _buildStartup(onboardingCompleted: true),
        );
      }
      return _buildStartup(onboardingCompleted: false);
    },
  );

  Widget _mainView() => MainView(
    trackingRepository: widget.trackingRepository,
    animateRecording: true,
  );

  Widget _buildStartup({required bool onboardingCompleted}) =>
      ListenableBuilder(
        listenable: Listenable.merge([_viewModel, _onboardingViewModel]),
        builder: (context, child) {
          final Widget fallback;
          if (!_viewModel.isReady) {
            fallback = _splash;
          } else if (onboardingCompleted) {
            fallback = _mainView();
          } else {
            fallback = StartupAccessibleView(
              viewModel: _onboardingViewModel,
              onComplete: _complete,
            );
          }
          final media = MediaQuery.of(context);
          if (!widget.animateOnboarding ||
              media.accessibleNavigation ||
              media.disableAnimations ||
              media.textScaler.scale(16) > 19) {
            return fallback;
          }
          return StartupArtboard(
            onLogoFinished: onboardingCompleted
                ? () => setState(() => _logoFinished = true)
                : null,
            onComplete: _complete,
            fallback: fallback,
            allowAnimationStart: !_viewModel.isReady,
          );
        },
      );
  static const _splash = Scaffold(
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
}
