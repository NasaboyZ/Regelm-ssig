import 'package:material_ui/material_ui.dart';

import '../../models/transfer_result.dart';
import '../../repositories/tracking_repository.dart';
import '../../theme/tracking_design.dart';
import '../../viewmodels/transfer_receive_view_model.dart';
import '../../viewmodels/transfer_result_view_model.dart';
import '../../viewmodels/transfer_send_view_model.dart';
import 'transfer_receive_view.dart';
import 'transfer_send_view.dart';

class TransferFlowView extends StatefulWidget {
  const TransferFlowView({super.key, required this.repository, this.receiver});

  final TrackingRepository repository;
  final TransferReceiveViewModel Function(Future<bool> Function())? receiver;

  @override
  State<TransferFlowView> createState() => _TransferFlowViewState();
}

class _TransferFlowViewState extends State<TransferFlowView> {
  Future<TransferSendViewModel>? _sending;
  TransferResultViewModel? _scanFailure;

  void _scan() => setState(() {
    _sending = null;
    _scanFailure = null;
  });

  void _showCode() => setState(() {
    _sending = TransferSendViewModel.fromRepository(widget.repository);
    _scanFailure = null;
  });

  void _complete(TransferResult result) {
    if (result is TransferSucceeded) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _scanFailure = TransferResultViewModel(result: result));
  }

  Future<bool> _confirmImport() async {
    if (!mounted) return false;
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const _ConfirmImportView()),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    if (_sending case final sending?) {
      return FutureBuilder(
        future: sending,
        builder: (context, snapshot) {
          if (snapshot.data case final model?) {
            return TransferSendView(viewModel: model, onScan: _scan);
          }
          return _status(
            snapshot.hasError
                ? 'QR-Code konnte nicht erstellt werden'
                : 'QR-Code wird vorbereitet …',
            action: snapshot.hasError ? _showCode : null,
            alternate: _scan,
            alternateLabel: 'Scannen',
          );
        },
      );
    }
    if (_scanFailure case final failure?) {
      return _status(
        failure.title,
        description: failure.description,
        action: _scan,
        alternate: _showCode,
        alternateLabel: 'Code zeigen',
      );
    }
    return _ScanSession(
      create: () =>
          widget.receiver?.call(_confirmImport) ??
          TransferReceiveViewModel(
            repository: widget.repository,
            confirmImport: _confirmImport,
          ),
      onShowCode: _showCode,
      onResult: _complete,
    );
  }

  Widget _status(
    String title, {
    String? description,
    VoidCallback? action,
    required VoidCallback alternate,
    required String alternateLabel,
  }) => TrackingFlowPage(
    header: TrackingBack(
      label: 'Datenübertragung',
      onPressed: () => Navigator.pop(context),
    ),
    centerContent: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (action == null) ...[
          const CircularProgressIndicator(color: TrackingColors.violet),
          const SizedBox(height: 16),
        ],
        Text(title, textAlign: TextAlign.center, style: TrackingType.title(26)),
        if (description != null) ...[
          const SizedBox(height: 12),
          Text(
            description,
            style: TrackingType.body(16, color: TrackingColors.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    ),
    actions: [
      if (action != null)
        TrackingButton(label: 'Erneut versuchen', onPressed: action),
      TrackingButton(
        label: alternateLabel,
        secondary: true,
        onPressed: alternate,
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Zurück zur Übersicht'),
      ),
    ],
  );
}

class _ScanSession extends StatefulWidget {
  const _ScanSession({
    required this.create,
    required this.onShowCode,
    required this.onResult,
  });

  final TransferReceiveViewModel Function() create;
  final VoidCallback onShowCode;
  final ValueChanged<TransferResult> onResult;

  @override
  State<_ScanSession> createState() => _ScanSessionState();
}

class _ScanSessionState extends State<_ScanSession> {
  late final TransferReceiveViewModel _model = widget.create();

  @override
  Widget build(BuildContext context) => TransferReceiveView(
    viewModel: _model,
    onShowCode: widget.onShowCode,
    onResult: widget.onResult,
  );
}

class _ConfirmImportView extends StatelessWidget {
  const _ConfirmImportView();

  @override
  Widget build(BuildContext context) => TrackingFlowPage(
    header: TrackingBack(
      label: 'Datenübertragung',
      onPressed: () => Navigator.pop(context, false),
    ),
    centerContent: true,
    content: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TrackingColors.lavender,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            radius: 48,
            backgroundColor: TrackingColors.paper,
            foregroundColor: TrackingColors.violet,
            child: Icon(Icons.phone_iphone, size: 48),
          ),
          const SizedBox(height: 16),
          Text(
            'Code erkannt',
            style: TrackingType.title(28),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Möchtest du die Zyklusdaten vom anderen Handy auf dieses Gerät übernehmen?',
            style: TrackingType.body(16, color: TrackingColors.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
    actions: [
      TrackingButton(
        label: 'Daten übernehmen',
        onPressed: () => Navigator.pop(context, true),
      ),
      TrackingButton(
        label: 'Abbrechen',
        secondary: true,
        onPressed: () => Navigator.pop(context, false),
      ),
    ],
  );
}
