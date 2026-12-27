import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyInformation extends StatelessWidget {
  const PrivacyInformation({super.key});

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    final uri = Uri.parse(
      'https://regelmaessig-webseite.vercel.app/datenschutz/',
    );
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // Show the address when no browser can open it.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: SelectableText(uri.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: const Text('Datenschutz'),
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    children: [
      const Text(
        'Deine Zyklusdaten, Notizen und Termine werden auf diesem Gerät verschlüsselt gespeichert. '
        'Wenn du Daten überträgst, zeigt dein Gerät verschlüsselte QR-Codes. Das andere Gerät benötigt deine Passphrase. '
        'Zum Scannen verarbeitet die App Kamerabilder auf dem Empfangsgerät. '
        'Erinnerungen erscheinen auf Wunsch als lokale Benachrichtigung. '
        'Bereits übertragene Einträge kannst du auf dem jeweiligen Empfangsgerät löschen.',
      ),
      TextButton(
        onPressed: () => _openPrivacyPolicy(context),
        child: const Text('Vollständige Datenschutzerklärung öffnen'),
      ),
    ],
  );
}
