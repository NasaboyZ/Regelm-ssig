import 'package:material_ui/material_ui.dart';

import '../../repositories/tracking_repository.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.trackingRepository});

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
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alle Daten wurden gelöscht.')),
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
