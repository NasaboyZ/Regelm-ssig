import 'package:material_ui/material_ui.dart';

Future<String?> requestTransferPassphrase(BuildContext context) =>
    showDialog<String>(
      context: context,
      builder: (_) => const _PassphraseDialog(),
    );

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog();

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  String _passphrase = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Transfer-Passphrase'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Gib auf beiden Geräten dieselbe geheime Passphrase ein.'),
        TextField(
          autofocus: true,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Passphrase'),
          onChanged: (value) => setState(() => _passphrase = value),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Abbrechen'),
      ),
      FilledButton(
        onPressed: _passphrase.trim().isEmpty
            ? null
            : () => Navigator.pop(context, _passphrase),
        child: const Text('Fortfahren'),
      ),
    ],
  );
}
