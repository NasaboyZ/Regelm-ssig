import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/transfer_result.dart';
import '../../theme/app_colors.dart';
import '../../theme/tracking_design.dart';
import '../../viewmodels/transfer_receive_view_model.dart';

class TransferReceiveView extends StatefulWidget {
  const TransferReceiveView({
    super.key,
    this.viewModel,
    this.onShowCode,
    this.onResult,
  });
  final TransferReceiveViewModel? viewModel;
  final VoidCallback? onShowCode;
  final ValueChanged<TransferResult>? onResult;

  @override
  State<TransferReceiveView> createState() => _TransferReceiveViewState();
}

class _TransferReceiveViewState extends State<TransferReceiveView>
    with WidgetsBindingObserver {
  late final TransferReceiveViewModel _model;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _model = widget.viewModel ?? TransferReceiveViewModel();
    WidgetsBinding.instance.addObserver(this);
    _model.addListener(_changed);
    _model.resume();
  }

  void _changed() {
    if (!mounted) return;
    final result = _model.result;
    if (result != null && !_finished) {
      _finished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.onResult case final callback?) {
          callback(result);
        } else {
          Navigator.of(context).pop<TransferResult>(result);
        }
      });
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _model.resume();
    } else {
      _model.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _model.removeListener(_changed);
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _model.camera;
    final ready =
        !_model.initializing &&
        !_model.paused &&
        camera != null &&
        camera.value.isInitialized;
    if (widget.onShowCode case final onShowCode?) {
      return _redesigned(ready ? camera : null, onShowCode);
    }
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('QR-Code scannen'),
        centerTitle: true,
        backgroundColor: AppColors.backgroundColor,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Multi-Layer-QR scannen',
                    style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Richte die Kamera auf den farbigen Code des bisherigen '
                    'Geräts. Der ganze Code und der schmale Farbbalken links '
                    'müssen sichtbar sein.',
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ColoredBox(
                      color: const Color(0xFF172C30),
                      child: AspectRatio(
                        aspectRatio: 3 / 4,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) => GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapUp: ready
                                    ? (details) => _model.focusAt(
                                        Offset(
                                          (details.localPosition.dx /
                                                  constraints.maxWidth)
                                              .clamp(0, 1),
                                          (details.localPosition.dy /
                                                  constraints.maxHeight)
                                              .clamp(0, 1),
                                        ),
                                      )
                                    : null,
                                child: ready
                                    ? Center(child: CameraPreview(camera))
                                    : Center(
                                        child: _model.paused
                                            ? const Icon(
                                                Icons.videocam_off_outlined,
                                                color: Colors.white,
                                                size: 48,
                                              )
                                            : const CircularProgressIndicator(
                                                color: Colors.white,
                                              ),
                                      ),
                              ),
                            ),
                            const IgnorePointer(
                              child: ExcludeSemantics(
                                child: CustomPaint(
                                  painter: _ScanFramePainter(),
                                ),
                              ),
                            ),
                            if (ready)
                              const Positioned(
                                left: 16,
                                right: 16,
                                bottom: 20,
                                child: Text(
                                  'Code mit Farbbalken im Rahmen halten',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    shadows: [
                                      Shadow(
                                        blurRadius: 5,
                                        color: Colors.black,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _model.paused
                        ? 'Kamera pausiert'
                        : _model.initializing
                        ? 'Kamera wird geöffnet …'
                        : 'Geräte ruhig halten',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Die QR-Codes werden gesammelt und erst nach vollständiger '
                    'Prüfung in die lokale Datenbank übernommen.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                  if (_model.expectedChunkCount != null) ...[
                    const SizedBox(height: 18),
                    LinearProgressIndicator(
                      value:
                          _model.receivedChunkCount /
                          _model.expectedChunkCount!,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(20),
                      color: AppColors.burntOrange,
                      backgroundColor: const Color(0xFFF0E0D8),
                      semanticsLabel:
                          'Empfangene Chunks: ${_model.receivedChunkCount} '
                          'von ${_model.expectedChunkCount}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _model.missingChunkIndexes.isEmpty
                          ? '${_model.receivedChunkCount} von '
                                '${_model.expectedChunkCount} Chunks empfangen'
                          : '${_model.receivedChunkCount} von '
                                '${_model.expectedChunkCount} Chunks empfangen · '
                                '${_model.missingChunkIndexes.length} fehlen',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.burntOrange,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Empfangen abbrechen'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _redesigned(
    CameraController? camera,
    VoidCallback onShowCode,
  ) => TrackingFlowPage(
    header: TrackingBack(
      label: 'Datenübertragung',
      onPressed: () => Navigator.pop(context),
    ),
    content: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      decoration: BoxDecoration(
        color: TrackingColors.violet,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'QR-Code scannen',
            textAlign: TextAlign.center,
            style: TrackingType.title(29, color: TrackingColors.paper),
          ),
          const SizedBox(height: 24),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 268),
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: TrackingColors.paper, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: ColoredBox(
                      color: const Color(0xFF302839),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) => GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: camera == null
                                  ? null
                                  : (details) => _model.focusAt(
                                      Offset(
                                        details.localPosition.dx /
                                            constraints.maxWidth,
                                        details.localPosition.dy /
                                            constraints.maxHeight,
                                      ),
                                    ),
                              child: camera == null
                                  ? const Icon(
                                      Icons.qr_code_scanner,
                                      color: Color(0xFFB9ADC8),
                                      size: 106,
                                    )
                                  : Center(child: CameraPreview(camera)),
                            ),
                          ),
                          const IgnorePointer(
                            child: Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Divider(
                                  color: Color(0xFFFFA375),
                                  thickness: 3,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Halte den QR-Code des anderen Geräts mit dem Farbbalken in den Rahmen.',
            textAlign: TextAlign.center,
            style: TrackingType.body(16, color: TrackingColors.paper),
          ),
          const SizedBox(height: 20),
          if (_model.expectedChunkCount case final expected?) ...[
            LinearProgressIndicator(
              value: _model.receivedChunkCount / expected,
              color: TrackingColors.paper,
              backgroundColor: TrackingColors.navigation,
            ),
            const SizedBox(height: 8),
          ],
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: TrackingColors.lavender,
              shape: StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                _model.expectedChunkCount != null
                    ? '${_model.receivedChunkCount} von ${_model.expectedChunkCount} Paketen empfangen'
                    : _model.paused
                    ? 'Kamera pausiert'
                    : camera == null
                    ? 'Kamera wird geöffnet …'
                    : 'Kameravorschau',
                textAlign: TextAlign.center,
                style: TrackingType.body(
                  13,
                  color: TrackingColors.violet,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: onShowCode,
        child: Text(
          'Code zeigen',
          style: TrackingType.body(
            15,
            color: TrackingColors.violet,
            weight: FontWeight.w600,
          ),
        ),
      ),
      TrackingButton(
        label: 'Zurück zur Übersicht',
        secondary: true,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

/// An aiming aid only: the decoder searches the entire original camera frame.
class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.82;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(16)));
    canvas.drawPath(
      outside,
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    final paint = Paint()
      ..color = const Color(0xFFB7DEDE)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const arm = 28.0;
    for (final (x, y, dx, dy) in [
      (rect.left, rect.top, 1.0, 1.0),
      (rect.right, rect.top, -1.0, 1.0),
      (rect.left, rect.bottom, 1.0, -1.0),
      (rect.right, rect.bottom, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + dy * arm)
          ..lineTo(x, y)
          ..lineTo(x + dx * arm, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ScanFramePainter oldDelegate) => false;
}
