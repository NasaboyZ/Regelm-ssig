import 'package:material_ui/material_ui.dart';

import '../../models/transfer_result.dart';
import '../../models/tracking_import.dart';
import '../../repositories/tracking_repository.dart';
import '../../theme/tracking_design.dart';
import '../../viewmodels/transfer_receive_view_model.dart';
import '../../viewmodels/transfer_result_view_model.dart';
import '../../viewmodels/transfer_send_view_model.dart';
import 'transfer_receive_view.dart';
import 'import_conflict_dialog.dart';
import 'transfer_passphrase_dialog.dart';
import 'transfer_send_view.dart';

typedef TransferReceiverFactory = TransferReceiveViewModel Function(
  Future<bool> Function() confirm,
  ResolveImportConflict resolve,
);

class TransferFlowView extends StatelessWidget {
  const TransferFlowView({super.key, required this.repository, this.receiver});

  final TrackingRepository repository;
  final TransferReceiverFactory? receiver;

  Future<void> _continue(BuildContext context) async {
    final imported = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _TransferRoleView(repository: repository, receiver: receiver),
      ),
    );
    if (context.mounted && imported == true) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => TrackingFlowPage(
    header: TrackingBack(
      label: 'Datenübertragung',
      onPressed: () => Navigator.pop(context),
    ),
    centerContent: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: TrackingColors.lavender,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Icon(Icons.qr_code_2, size: 48, color: TrackingColors.violet),
                Icon(Icons.arrow_forward, color: TrackingColors.violet),
                Icon(
                  Icons.qr_code_scanner,
                  size: 48,
                  color: TrackingColors.violet,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Zyklusdaten übertragen', style: TrackingType.title(32)),
        const SizedBox(height: 12),
        Text(
          'Übertrage deine Zykluseinträge, Notizen, Messwerte und Termine '
          'direkt auf dein neues Gerät.',
          style: TrackingType.body(16, color: TrackingColors.muted),
        ),
        const SizedBox(height: 12),
        Text(
          'Dein bisheriges Gerät zeigt farbige QR-Codes. Mit dem neuen Gerät '
          'scannst du die Codes und bestätigst die Übernahme.',
          style: TrackingType.body(16, color: TrackingColors.muted),
        ),
      ],
    ),
    actions: [
      TrackingButton(label: 'Weiter', onPressed: () => _continue(context)),
    ],
  );
}

class _TransferRoleView extends StatelessWidget {
  const _TransferRoleView({required this.repository, required this.receiver});

  final TrackingRepository repository;
  final TransferReceiverFactory? receiver;

  Future<void> _open(BuildContext context, {required bool sending}) async {
    final phrase = sending
        ? await requestTransferPassphrase(context, sending: true)
        : null;
    if (!context.mounted || (sending && phrase == null)) return;
    final imported = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => sending
            ? _TransferSendPage(repository: repository, passphrase: phrase!)
            : _TransferReceivePage(repository: repository, receiver: receiver),
      ),
    );
    if (context.mounted && imported == true) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => TrackingFlowPage(
    header: TrackingBack(
      label: 'Datenübertragung',
      onPressed: () => Navigator.pop(context),
    ),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        Text('Was möchtest du tun?', style: TrackingType.title(32)),
        const SizedBox(height: 24),
        _TransferRoleTile(
          title: 'Daten senden',
          description:
              'QR-Codes anzeigen. Sie enthalten deine Daten verschlüsselt.',
          icon: Icons.qr_code_2,
          onTap: () => _open(context, sending: true),
        ),
        const SizedBox(height: 12),
        _TransferRoleTile(
          title: 'Daten empfangen',
          description: 'QR-Codes vom anderen Gerät mit der Kamera scannen.',
          icon: Icons.qr_code_scanner,
          onTap: () => _open(context, sending: false),
        ),
      ],
    ),
    actions: const [],
  );
}

class _TransferRoleTile extends StatelessWidget {
  const _TransferRoleTile({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: TrackingColors.lavender,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: TrackingColors.paper,
        foregroundColor: TrackingColors.violet,
        child: Icon(icon),
      ),
      title: Text(title, style: TrackingType.body(17, weight: FontWeight.w600)),
      subtitle: Text(
        description,
        style: TrackingType.body(14, color: TrackingColors.muted),
      ),
      trailing: const Icon(Icons.chevron_right, color: TrackingColors.violet),
      onTap: onTap,
    ),
  );
}

class _TransferSendPage extends StatefulWidget {
  const _TransferSendPage({required this.repository, required this.passphrase});
  final String passphrase;

  final TrackingRepository repository;

  @override
  State<_TransferSendPage> createState() => _TransferSendPageState();
}

class _TransferSendPageState extends State<_TransferSendPage> {
  late Future<TransferSendViewModel> _sending = _prepareCode();

  Future<TransferSendViewModel> _prepareCode() =>
      TransferSendViewModel.fromRepository(
        widget.repository,
        passphrase: widget.passphrase,
      );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _sending,
    builder: (context, snapshot) {
      if (snapshot.data case final model?) {
        return TransferSendView.inFlow(viewModel: model);
      }
      return _TransferStatus(
        header: 'Daten senden',
        title: snapshot.hasError
            ? 'QR-Code konnte nicht erstellt werden'
            : 'QR-Code wird vorbereitet …',
        retry: snapshot.hasError
            ? () => setState(() => _sending = _prepareCode())
            : null,
      );
    },
  );
}

class _TransferReceivePage extends StatefulWidget {
  const _TransferReceivePage({
    required this.repository,
    required this.receiver,
  });

  final TrackingRepository repository;
  final TransferReceiverFactory? receiver;

  @override
  State<_TransferReceivePage> createState() => _TransferReceivePageState();
}

class _TransferReceivePageState extends State<_TransferReceivePage> {
  TransferResultViewModel? _scanFailure;

  void _complete(TransferResult result) {
    if (ModalRoute.isCurrentOf(context) != true) return;
    if (result is TransferSucceeded) {
      if (result.reminderWarning case final warning?) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(warning)));
      }
      Navigator.pop(context, true);
      return;
    }
    setState(() => _scanFailure = TransferResultViewModel(result: result));
  }

  Future<ImportChoice> _resolve(String field, String local, String incoming) =>
      resolveImportConflict(context, field, local, incoming);

  Future<bool> _confirmImport() async {
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return false;
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const _ConfirmImportView()),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    if (_scanFailure case final failure?) {
      return _TransferStatus(
        header: 'Daten empfangen',
        title: failure.title,
        description: failure.description,
        retry: () => setState(() => _scanFailure = null),
      );
    }
    return _ScanSession(
      create: () =>
          widget.receiver?.call(_confirmImport, _resolve) ??
          TransferReceiveViewModel(
            repository: widget.repository,
            confirmImport: _confirmImport,
            resolveConflict: _resolve,
            requestPassphrase: () =>
                requestTransferPassphrase(context, sending: false),
          ),
      onResult: _complete,
    );
  }
}

class _TransferStatus extends StatelessWidget {
  const _TransferStatus({
    required this.header,
    required this.title,
    this.description,
    this.retry,
  });

  final String header;
  final String title;
  final String? description;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => TrackingFlowPage(
    header: TrackingBack(
      label: header,
      onPressed: () => Navigator.pop(context),
    ),
    centerContent: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (retry == null) ...[
          const CircularProgressIndicator(color: TrackingColors.violet),
          const SizedBox(height: 16),
        ],
        Text(title, textAlign: TextAlign.center, style: TrackingType.title(26)),
        if (description case final detail?) ...[
          const SizedBox(height: 12),
          Text(
            detail,
            style: TrackingType.body(16, color: TrackingColors.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    ),
    actions: [
      if (retry != null)
        TrackingButton(label: 'Erneut versuchen', onPressed: retry),
      TrackingButton(
        label: 'Zur Rollenauswahl',
        secondary: true,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

class _ScanSession extends StatefulWidget {
  const _ScanSession({required this.create, required this.onResult});

  final TransferReceiveViewModel Function() create;
  final ValueChanged<TransferResult> onResult;

  @override
  State<_ScanSession> createState() => _ScanSessionState();
}

class _ScanSessionState extends State<_ScanSession> {
  late final TransferReceiveViewModel _model = widget.create();

  @override
  Widget build(BuildContext context) =>
      TransferReceiveView.inFlow(viewModel: _model, onResult: widget.onResult);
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
