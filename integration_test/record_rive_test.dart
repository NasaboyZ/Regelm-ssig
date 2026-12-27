import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/repositories/tracking_repository.dart';
import 'package:regelmaessig/viewmodels/record_view_model.dart';
import 'package:regelmaessig/views/record/record_view.dart';
import 'package:regelmaessig/views/startup_artboard.dart';
import 'package:rive/rive.dart' as rive;

import '../test/record_test.dart' show MemoryStorage, FakeReminders;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Rive plays the original introduction and handles its buttons', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StartupArtboard(
          onComplete: () => completed = true,
          fallback: const Text('Rive unavailable'),
        ),
      ),
    );
    final canvas = find.byType(rive.RiveWidget);
    final next = find.byKey(const ValueKey('startup-next'));
    final back = find.byKey(const ValueKey('startup-back'));
    for (var i = 0; i < 40 && canvas.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final controller = tester.widget<rive.RiveWidget>(canvas).controller;
    expect(controller.artboard.name, 'Onboarding');
    expect(controller.artboard.animationCount(), greaterThanOrEqualTo(4));
    for (final name in [
      '01 · Start',
      '01 · Deine private Zyklus-App',
      '02 · Lokal und verschlüsselt',
      '03 · Handywechsel',
    ]) {
      final artboard = controller.file.artboard(name);
      expect(artboard, isNotNull);
      artboard?.dispose();
    }
    expect(next, findsNothing);
    for (var i = 0; i < 50 && next.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.bySemanticsLabel('Weiter'), findsOneWidget);
    expect(back, findsNothing);

    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 150));
    }

    await tap(next);
    expect(back, findsOneWidget);
    await tap(back);
    expect(back, findsNothing);
    await tap(next);
    await tap(next);
    expect(find.bySemanticsLabel('Regelmässig starten'), findsOneWidget);
    await tap(next);
    expect(completed, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Returning users see the animated logo before the home screen', (
    tester,
  ) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            if (finished) return const Text('Hauptansicht');
            return StartupArtboard(
              onLogoFinished: () => setState(() => finished = true),
              onComplete: () => fail('Onboarding opened on a returning launch'),
              fallback: const Text('Lädt'),
            );
          },
        ),
      ),
    );
    var sawAnimation = false;
    for (var i = 0; i < 100 && !finished; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      for (final canvas in tester.widgetList<rive.RiveWidget>(
        find.byType(rive.RiveWidget),
      )) {
        expect(canvas.controller.artboard.name, '01 · Start');
        sawAnimation = true;
      }
      expect(find.byKey(const ValueKey('startup-next')), findsNothing);
    }
    await tester.pump();
    expect(sawAnimation, isTrue);
    expect(find.text('Hauptansicht'), findsOneWidget);
  });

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
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      RecordView(viewModel: viewModel, animate: true),
                ),
              ),
              child: const Text('Heute erfassen'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Heute erfassen'));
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
    final appointmentPage = tester.widget<rive.RiveWidget>(canvas).controller;
    await tester.tap(find.text('Neuer Termin'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester.widget<rive.RiveWidget>(canvas).controller,
      same(appointmentPage),
    );
    await tester.enterText(
      find.byKey(const ValueKey('appointment-title')),
      'Kontrolle',
    );
    await tester.tap(find.byKey(const ValueKey('record-save')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Termine, gespeichert'), findsOneWidget);

    await open('notes', 'Notizen');
    final notePage = tester.getRect(canvas);
    await tester.tapAt(
      Offset(notePage.center.dx, notePage.top + notePage.height * 76 / 874),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DatePickerDialog), findsNothing);
    final note = find.byType(TextFormField);
    await tester.tap(note);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsNothing);
    await tester.enterText(note, 'Eine Tagesnotiz');
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    await tester.enterText(note, '');
    await tester.pump(const Duration(milliseconds: 300));
    expect(viewModel.entry.note, isEmpty);
    await tester.enterText(note, 'Eine Tagesnotiz\nmit zwei Zeilen');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('record-save')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Notizen, gespeichert'), findsOneWidget);
    expect(
      storage.value!.days[localDay(date)]!.note,
      'Eine Tagesnotiz\nmit zwei Zeilen',
    );
    final overviewBack = find.byKey(const ValueKey('record-overview-back'));
    expect(overviewBack, findsOneWidget);
    await tester.tap(overviewBack);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Heute erfassen'), findsOneWidget);
    expect(find.byType(RecordView), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
