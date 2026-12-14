import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regelmaessig/debug/demo_tracking_storage.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/repositories/tracking_repository.dart';
import 'package:regelmaessig/views/settings/settings_view.dart';

void main() {
  testWidgets('clears local data after confirmation', (tester) async {
    final storage = DemoTrackingStorage(
      TrackingSnapshot(
        days: {
          DateTime(2026, 11, 22): DayEntry(
            date: DateTime(2026, 11, 22),
            note: 'Lokaler Eintrag',
          ),
        },
      ),
    );
    final repository = TrackingRepository(storage);
    await repository.load();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsView(trackingRepository: repository)),
      ),
    );
    await tester.tap(find.text('Alle Daten löschen'));
    await tester.pumpAndSettle();
    expect(find.text('Alle Daten löschen?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();

    expect(repository.snapshot.days, isEmpty);
    expect(find.text('Alle Daten wurden gelöscht.'), findsOneWidget);
  });
}
