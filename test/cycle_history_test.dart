import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regelmaessig/viewmodels/cycle_history_view_model.dart';
import 'package:regelmaessig/views/cycle/cycle_history_view.dart';

void main() {
  test('Calendar crosses years and returns to the current month', () {
    final model = CycleHistoryViewModel(clock: () => DateTime(2026, 12, 18));
    addTearDown(model.dispose);
    model.nextMonth();
    expect(model.month, DateTime(2027, 1));
    model.previousMonth();
    expect(model.month, DateTime(2026, 12));
    model.selectMonth(DateTime(2024, 2, 29));
    expect(model.month, DateTime(2024, 2));
    model.showToday();
    expect(model.month, DateTime(2026, 12));
  });

  testWidgets('Month selection, today and real calendar markings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final model = CycleHistoryViewModel(
      clock: () => DateTime(2026, 9, 18),
      periodDays: {for (var day = 8; day <= 12; day++) DateTime(2026, 9, day)},
      entryDays: {DateTime(2026, 9, 18, 12)},
      predictedDays: {DateTime(2026, 10, 6)},
    );
    addTearDown(model.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CycleHistoryView(viewModel: model)),
      ),
    );
    expect(find.text('September 2026'), findsOneWidget);
    expect(
      find.bySemanticsLabel('8. September 2026, Eingetragen'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('18. September 2026, Heute, Eintrag vorhanden'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Nächster Monat'));
    await tester.pump();
    expect(find.text('Oktober 2026'), findsOneWidget);
    expect(find.bySemanticsLabel('6. Oktober 2026, Vorschau'), findsOneWidget);
    await tester.tap(find.byTooltip('Monat wählen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nächstes Jahr'));
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Feb'));
    await tester.pumpAndSettle();
    expect(find.text('Februar 2027'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Heute'));
    await tester.pump();
    expect(find.text('September 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Heute is beside the title and resets the selected day', (
    tester,
  ) async {
    final model = CycleHistoryViewModel(clock: () => DateTime(2026, 9, 18));
    addTearDown(model.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CycleHistoryView(viewModel: model)),
      ),
    );
    final today = find.text('Heute, 18. Sep.');
    final title = find.text('Kalender');
    expect(tester.getCenter(today).dx, greaterThan(tester.getCenter(title).dx));
    expect(tester.getCenter(today).dy, tester.getCenter(title).dy);
    await tester.tap(find.byKey(const ValueKey('day-2026-9-9')));
    await tester.pumpAndSettle();
    expect(model.selectedDay, DateTime(2026, 9, 9));
    final semantics = tester.widget<Semantics>(
      find.bySemanticsLabel('9. September 2026'),
    );
    expect(semantics.properties.selected, isTrue);
    await tester.tap(today);
    await tester.pumpAndSettle();
    expect(model.selectedDay, DateTime(2026, 9, 18));
    expect(
      tester
          .widget<Semantics>(find.bySemanticsLabel('9. September 2026'))
          .properties
          .selected,
      isFalse,
    );
  });

  testWidgets('Calendar swipes both ways and opens its legend', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final model = CycleHistoryViewModel(clock: () => DateTime(2026, 9, 18));
    addTearDown(model.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CycleHistoryView(viewModel: model)),
      ),
    );

    await tester.fling(
      find.byKey(const ValueKey('day-2026-9-17')),
      const Offset(-140, 0),
      700,
    );
    await tester.pumpAndSettle();
    expect(model.month, DateTime(2026, 10));
    await tester.fling(
      find.byKey(const ValueKey('day-2026-10-15')),
      const Offset(140, 0),
      700,
    );
    await tester.pumpAndSettle();
    expect(model.month, DateTime(2026, 9));

    await tester.ensureVisible(find.text('Legende'));
    await tester.tap(find.text('Legende'));
    await tester.pumpAndSettle();
    expect(find.text('Kalenderlegende'), findsOneWidget);
    expect(find.text('Erwartete Periode'), findsOneWidget);
    await tester.tap(find.byTooltip('Legende schliessen'));
    await tester.pumpAndSettle();
    expect(find.text('Kalenderlegende'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Narrow screen with enlarged text and a six-week month', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final model = CycleHistoryViewModel(clock: () => DateTime(2026, 3, 31));
    addTearDown(model.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: Scaffold(body: CycleHistoryView(viewModel: model)),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Noch keine Einträge'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Noch keine Einträge'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
