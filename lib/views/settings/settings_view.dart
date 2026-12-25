import 'package:material_ui/material_ui.dart';

import '../../services/appointment_reminders.dart';
import '../../repositories/tracking_repository.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({
    super.key,
    required this.trackingRepository,
    this.reminders,
  });
  final AppointmentReminders? reminders;

  final TrackingRepository trackingRepository;

  Future<void> _clearData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alle Daten löschen?'),
        content: const Text(
          'Alle gespeicherten Daten und lokalen Zwischenspeicher dieser App '
          'werden dauerhaft vom Telefon gelöscht.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await trackingRepository.clear();
      final warning = await reminders?.synchronize(trackingRepository.snapshot);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(warning ?? 'Alle Daten wurden gelöscht.')),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Die Daten konnten nicht gelöscht werden.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
    children: [
      Text('Einstellungen', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      Text(
        'Verwalte deine lokalen Daten und die Privatsphäre dieser App.',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      const SizedBox(height: 28),
      const ExpansionTile(
        title: Text('Datenschutz'),
        childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            'Deine Zyklusdaten, Notizen und Termine werden auf diesem Gerät verschlüsselt gespeichert. '
            'Wenn du Daten überträgst, zeigt dein Gerät verschlüsselte QR-Codes. Das andere Gerät benötigt deine Passphrase. '
            'Zum Scannen verarbeitet die App Kamerabilder auf dem Empfangsgerät. '
            'Erinnerungen erscheinen auf Wunsch als lokale Benachrichtigung. '
            'Mit „Alle Daten löschen“ entfernst du deine Einträge auf diesem Gerät. '
            'Bereits übertragene Einträge kannst du auf dem jeweiligen Empfangsgerät löschen.',
          ),
        ],
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.delete_sweep_outlined),
          title: const Text('Alle Daten löschen'),
          subtitle: const Text(
            'Gespeicherte Daten und lokale Zwischenspeicher entfernen',
          ),
          onTap: () => _clearData(context),
        ),
      ),
    ],
  );
}
