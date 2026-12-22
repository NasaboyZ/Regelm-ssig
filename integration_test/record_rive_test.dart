import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/repositories/tracking_repository.dart';
import 'package:regelmaessig/viewmodels/record_view_model.dart';
import 'package:regelmaessig/views/record/record_view.dart';
import 'package:rive/rive.dart' as rive;

import '../test/record_test.dart' show MemoryStorage, FakeReminders;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('original Rive artboards save into the dated record', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final repository = TrackingRepository(storage);
    final date = DateTime(2026, 10, 10);
    final viewModel = RecordViewModel(
      repository: repository,
      reminders: FakeReminders(),
      date: date,
    );
    addTearDown(repository.dispose);
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(
      MaterialApp(home: RecordView(viewModel: viewModel, animate: true)),
    );
    final canvas = find.byType(rive.RiveWidget);
    for (var i = 0; i < 40 && canvas.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(canvas, findsOneWidget);
    expect(
      tester.widget<rive.RiveWidget>(canvas).controller.artboard.name,
      'Tageserfassung',
    );

    Future<void> open(String category, String artboard) async {
      await tester.tap(find.byKey(ValueKey('category-$category')));
      await tester.pump(const Duration(milliseconds: 180));
      final active = tester.widget<rive.RiveWidget>(canvas).controller.artboard;
      expect(active.name, artboard);
      expect(active.stateMachineCount(), greaterThan(0));
    }

    await open('mood', 'Stimmung');
    final area = tester.getRect(canvas);
    await tester.tapAt(
      Offset(
        area.left + area.width * 131 / 403,
        area.top + area.height * 525 / 874,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(viewModel.entry.selections['mood'], {'calm'});
    await tester.tap(find.byKey(const ValueKey('record-save')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester.widget<rive.RiveWidget>(canvas).controller.artboard.name,
      'Tageserfassung',
    );
    expect(find.bySemanticsLabel('Stimmung, gespeichert'), findsOneWidget);
    expect(storage.value!.days[localDay(date)]!.selections['mood'], {'calm'});
    for (final (category, artboard) in [
      ('bleeding', 'Blutung'),
      ('symptoms', 'Körperliche Symptome'),
      ('sexual', 'Sexuelle Aktivität'),
      ('contraception', 'Verhütung'),
      ('tests', 'Tests'),
      ('measurements', 'Temperatur & Gewicht'),
      ('appointments', 'Termine'),
      ('notes', 'Notizen'),
    ]) {
      await open(category, artboard);
      await tester.tap(find.bySemanticsLabel('Zurück'));
      await tester.pump(const Duration(milliseconds: 150));
    }
    await open('measurements', 'Temperatur & Gewicht');
    await tester.tap(find.bySemanticsLabel('Temperatur erhöhen'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(viewModel.entry.temperature, 37.1);
    await tester.tap(find.byKey(const ValueKey('record-save')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.bySemanticsLabel('Temperatur & Gewicht, gespeichert'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Stimmung, gespeichert'), findsOneWidget);

    await open('appointments', 'Termine');
    await tester.tap(find.bySemanticsLabel('Termine bearbeiten'));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(
      find.byKey(const ValueKey('appointment-title')),
      'Kontrolle',
    );
    await tester.tap(find.byKey(const ValueKey('record-save')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Termine, gespeichert'), findsOneWidget);

    await open('notes', 'Notizen');
    await tester.tap(find.bySemanticsLabel('Notiz bearbeiten'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), 'Eine Tagesnotiz');
    await tester.tap(find.text('Übernehmen'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('record-save')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Notizen, gespeichert'), findsOneWidget);
    expect(storage.value!.days[localDay(date)]!.note, 'Eine Tagesnotiz');
    await tester.pumpWidget(const SizedBox());
  });
}
