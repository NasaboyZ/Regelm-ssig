import 'package:material_ui/material_ui.dart';

Future<String?> requestTransferPassphrase(
  BuildContext context, {
  required bool sending,
}) {
  var phrase = '';
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        scrollable: true,
        title: const Text('Transfer-Passphrase'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sending
                  ? 'Wähle mehrere zufällige Wörter mit insgesamt mindestens 16 Zeichen. Gib dieselbe Passphrase später auf dem Empfangsgerät ein.'
                  : 'Gib die Passphrase ein, die du auf dem Sendegerät gewählt hast.',
            ),
            TextField(
              autofocus: true,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Passphrase'),
              onChanged: (value) => refresh(() => phrase = value),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: phrase.trim().length < 16
                ? null
                : () => Navigator.pop(context, phrase),
            child: const Text('Bestätigen'),
          ),
        ],
      ),
    ),
  );
}
