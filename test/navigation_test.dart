import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:regelmaessig/debug/demo_tracking_storage.dart';
import 'package:regelmaessig/dependencies.dart';
import 'package:regelmaessig/main.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/viewmodels/startup_view_model.dart';
import 'package:regelmaessig/widgets/bottom_navigation_bar.dart';
import 'package:regelmaessig/views/transfer/transfer_flow_view.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    configureDependencies(
      trackingStorage: DemoTrackingStorage(TrackingSnapshot()),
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

    await tester.tap(find.byTooltip('Datenübertragung'));
    await tester.pumpAndSettle();
    expect(find.byType(TransferFlowView), findsOneWidget);
    expect(find.byType(AppBottomNavigationBar), findsNothing);
    await tester.ensureVisible(find.text('Zurück zur Übersicht'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zurück zur Übersicht'));
    await tester.pumpAndSettle();
    expectSelected(0);
  });
}
