import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

import '../services/rive_app_artboards.dart';

const startupPaper = Color(0xFFFDFBF7);

class StartupArtboard extends StatefulWidget {
  const StartupArtboard({
    super.key,
    required this.onComplete,
    required this.fallback,
  });

  final VoidCallback onComplete;
  final Widget fallback;

  @override
  State<StartupArtboard> createState() => _StartupArtboardState();
}

class _StartupArtboardState extends State<StartupArtboard> {
  rive.File? _file;
  rive.RiveWidgetController? _controller;
  rive.ViewModelInstance? _bindings;
  bool _unavailable = false;
  bool _completed = false;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    rive.File? file;
    rive.RiveWidgetController? controller;
    rive.ViewModelInstance? bindings;
    try {
      file = await loadRiveAppArtboards('assets/rive/onboarding.riv');
      if (!mounted) {
        file?.dispose();
        return;
      }
      if (file == null) {
        setState(() => _unavailable = true);
        return;
      }
      controller = rive.RiveWidgetController(
        file,
        artboardSelector: rive.ArtboardSelector.byName('Onboarding'),
      );
      bindings = controller.dataBind(rive.DataBind.auto());
      final step = bindings.number('step');
      final deviceChrome = bindings.number('deviceChrome');
      final start = bindings.trigger('start');
      if (step == null || deviceChrome == null || start == null) {
        throw StateError('Fehlende Datenbindung im Rive-Onboarding');
      }
      deviceChrome.value = 0;
      step.addListener((value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _step == value.toInt()) return;
          setState(() => _step = value.toInt());
        });
      });
      start.addListener((_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _completed) return;
          _completed = true;
          widget.onComplete();
        });
      });
      setState(() {
        _file = file;
        _controller = controller;
        _bindings = bindings;
      });
    } catch (error) {
      controller?.dispose();
      bindings?.dispose();
      file?.dispose();
      debugPrint('Rive-Onboarding konnte nicht geladen werden: $error');
      if (mounted) setState(() => _unavailable = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _bindings?.dispose();
    _file?.dispose();
    super.dispose();
  }

  void _next() {
    final path = switch (_step) {
      1 => 'willkommen/next',
      2 => 'datenschutz/next',
      3 => 'handywechsel/start',
      _ => null,
    };
    if (path != null) _bindings?.trigger(path)?.trigger();
  }

  void _back() {
    final path = switch (_step) {
      2 => 'datenschutz/back',
      3 => 'handywechsel/back',
      _ => null,
    };
    if (path != null) _bindings?.trigger(path)?.trigger();
  }

  @override
  Widget build(BuildContext context) {
    if (_unavailable) return widget.fallback;
    final controller = _controller;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: _step < 2,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          backgroundColor: startupPaper,
          body: controller == null
              ? const SizedBox.expand()
              : Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 402,
                      height: 874,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: rive.RiveWidget(
                              controller: controller,
                              fit: rive.Fit.fill,
                            ),
                          ),
                          if (_step >= 1)
                            _control(
                              const Rect.fromLTWH(24, 760, 354, 74),
                              const ValueKey('startup-next'),
                              _step == 3 ? 'Regelmässig starten' : 'Weiter',
                              _next,
                            ),
                          if (_step >= 2)
                            _control(
                              const Rect.fromLTWH(20, 53, 53, 53),
                              const ValueKey('startup-back'),
                              'Zurück',
                              _back,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _control(Rect bounds, Key key, String label, VoidCallback onTap) =>
      Positioned.fromRect(
        rect: bounds,
        child: Semantics(
          key: key,
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
          ),
        ),
      );
}
