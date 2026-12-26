import 'package:material_ui/material_ui.dart';

import '../../models/tracking_import.dart';

Future<ImportChoice> resolveImportConflict(
  BuildContext context,
  String field,
  String local,
  String incoming,
) async {
  if (!context.mounted) return ImportChoice.cancel;
  return await showDialog<ImportChoice>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('Welchen Wert möchtest du behalten?\n$field'),
          children: [
            for (final (choice, label, value) in [
              (ImportChoice.local, 'Auf diesem Gerät', local),
              (ImportChoice.incoming, 'Vom anderen Gerät', incoming),
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, choice),
                child: ListTile(title: Text(label), subtitle: Text(value)),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, ImportChoice.cancel),
              child: const Text('Import abbrechen'),
            ),
          ],
        ),
      ) ??
      ImportChoice.cancel;
}
