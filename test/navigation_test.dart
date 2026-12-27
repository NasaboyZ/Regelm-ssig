import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:regelmaessig/dependencies.dart';
import 'package:regelmaessig/main.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/viewmodels/startup_view_model.dart';
import 'package:regelmaessig/views/transfer/transfer_flow_view.dart';
import 'package:regelmaessig/views/transfer/transfer_receive_view.dart';
import 'package:regelmaessig/widgets/bottom_navigation_bar.dart';
import 'package:regelmaessig/widgets/transfer/mlqr_raster_view.dart';

import 'support/memory_tracking_storage.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUp(() {
    configureDependencies(
      trackingStorage: MemoryTrackingStorage(TrackingSnapshot()),
    );
  });
  tearDown(() => GetIt.instance.reset());

  testWidgets('Navigation animates between every tab and opens its content', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(animateOnboarding: false));
    await tester.pump(StartupViewModel.splashDuration);
    await tester.tap(find.text('Weiter'));
    await tester.pump();
    await tester.tap(find.text('Weiter'));
    await tester.pump();
    await tester.tap(find.text('Regelmässig starten'));
    await tester.pumpAndSettle();

    final navigation = find.byType(AppBottomNavigationBar);
    final indicator = find.descendant(
      of: navigation,
      matching: find.byType(AnimatedPositioned),
    );
    const labels = ['Heute', 'Kalender', 'Verlauf'];
    const content = ['Noch keine Zyklusdaten', 'Kalender', 'Verlauf'];
    Finder tab(int index) => find.byTooltip(labels[index]);

    void expectSelected(int index) {
      expect(
        tester.getCenter(indicator).dx,
        closeTo(tester.getCenter(tab(index)).dx, 0.1),
      );
      expect(
        tester
            .widget<Semantics>(
              find.descendant(
                of: navigation,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Semantics &&
                      widget.properties.label == labels[index],
                ),
              ),
            )
            .properties
            .selected,
        isTrue,
      );
      expect(find.text(content[index]), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    expectSelected(0);
    for (final target in [1, 2, 0, 2, 1, 0]) {
      final start = tester.getCenter(indicator).dx;
      final end = tester.getCenter(tab(target)).dx;
      await tester.tap(tab(target));
      await tester.pump();
      expect(tester.getCenter(indicator).dx, closeTo(start, 0.1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getCenter(indicator).dx,
        inExclusiveRange(start < end ? start : end, start < end ? end : start),
      );
      await tester.pumpAndSettle();
      expectSelected(target);
    }

    await tester.tap(tab(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    expect(find.text('Alle Daten löschen'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Datenübertragung'));
    await tester.pumpAndSettle();
    expect(find.byType(TransferFlowView), findsOneWidget);
    expect(find.byType(AppBottomNavigationBar), findsNothing);
    expect(find.text('Zyklusdaten übertragen'), findsOneWidget);
    expect(find.text('Daten empfangen'), findsNothing);
    expect(find.byType(TransferReceiveView), findsNothing);
    expect(tester.takeException(), isNull);

    final next = find.text('Weiter');
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('Zyklusdaten übertragen'), findsNothing);
    expect(find.text('Daten empfangen'), findsOneWidget);
    expect(find.byType(TransferReceiveView), findsNothing);

    await tester.tap(find.text('Daten senden'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Navigation test fixture');
    await tester.pump();
    await tester.tap(find.text('Bestätigen'));
    for (
      var i = 0;
      i < 100 && find.byType(MlqrRasterView).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
    }
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 2),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Daten empfangen'), findsNothing);
    expect(find.text('Dein QR-Code'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(
      find
          .text(
            'Öffne den Scanner auf deinem Gerät und richte ihn auf diesen Code.',
          )
          .hitTestable(),
      findsOneWidget,
    );
    final raster = find.byType(MlqrRasterView);
    expect(raster, findsOneWidget);
    final qrPaint = find.descendant(
      of: raster,
      matching: find.byType(CustomPaint),
    );
    expect(tester.getSize(qrPaint).width, greaterThan(330));
    expect(qrPaint.hitTestable(), findsOneWidget);
    expect(
      find.bySemanticsLabel('Multi-Layer-QR-Code mit Transferdaten'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    final backToRoles = find.text('Zur Rollenauswahl');
    expect(backToRoles.hitTestable(), findsOneWidget);
    final backArrow = find.byTooltip('Zurück');
    expect(
      tester.getTopLeft(backArrow).dy,
      lessThan(tester.getTopLeft(qrPaint).dy),
    );
    await tester.tap(backArrow);
    await tester.pumpAndSettle();
    expect(find.text('Was möchtest du tun?'), findsOneWidget);
    await tester.tap(find.text('Daten senden'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Navigation test fixture');
    await tester.pump();
    await tester.tap(find.text('Bestätigen'));
    for (
      var i = 0;
      i < 100 && find.byType(MlqrRasterView).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
    }
    await tester.pumpAndSettle();
    expect(raster, findsOneWidget);
    await tester.tap(backToRoles);
    await tester.pumpAndSettle();
    expect(find.text('Was möchtest du tun?'), findsOneWidget);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    expect(find.text('Zyklusdaten übertragen'), findsOneWidget);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    expectSelected(0);
  });
}
