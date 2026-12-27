import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regelmaessig/main.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/repositories/tracking_repository.dart';
import 'package:regelmaessig/viewmodels/startup_view_model.dart';
import 'package:regelmaessig/views/main_view.dart';
import 'package:regelmaessig/views/startup_artboard.dart';
import 'package:rive/rive.dart' as rive;

import 'support/memory_tracking_storage.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('Animated startup shows the splash while Rive loads', (
    tester,
  ) async {
    final loading = Completer<rive.File?>();
    await tester.pumpWidget(
      MaterialApp(
        home: StartupArtboard(
          loadArtboard: () => loading.future,
          onComplete: () {},
          fallback: const Scaffold(body: Text('Regelmässig')),
        ),
      ),
    );

    expect(find.text('Regelmässig'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Regelmässig'), findsOneWidget);

    loading.complete(null);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Incomplete onboarding repeats, completed onboarding survives restart',
    (tester) async {
      final repository = TrackingRepository(
        MemoryTrackingStorage(TrackingSnapshot()),
      );
      addTearDown(repository.dispose);
      const splash = ValueKey('startup-splash');
      await tester.pumpWidget(
        MyApp(trackingRepository: repository, animateOnboarding: false),
      );
      expect(find.byKey(splash), findsOneWidget);
      expect(find.text('Regelmässig'), findsOneWidget);
      expect(find.byType(MainView), findsNothing);

      await tester.pump(
        StartupViewModel.splashDuration - const Duration(milliseconds: 1),
      );
      expect(find.byKey(splash), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.byKey(splash), findsNothing);
      expect(find.text('Deine private Zyklus-App'), findsOneWidget);
      await tester.tap(find.text('Weiter'));
      await tester.pump();
      expect(find.text('Deine Daten bleiben bei dir'), findsOneWidget);
      await tester.tap(find.text('Weiter'));
      await tester.pump();
      expect(find.text('Neues Handy? Dein Zyklus zieht mit.'), findsOneWidget);
      // Closing on the last page still counts as an unfinished introduction.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MyApp(trackingRepository: repository, animateOnboarding: false),
      );
      await tester.pump(StartupViewModel.splashDuration);
      expect(find.text('Schritt 1 von 3'), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Weiter'));
        await tester.pump();
      }
      await tester.tap(find.text('Regelmässig starten'));
      await tester.pumpAndSettle();
      expect(find.byType(MainView), findsOneWidget);
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await (await SharedPreferences.getInstance()).reload();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MyApp(trackingRepository: repository, animateOnboarding: false),
      );
      await tester.pump();
      expect(find.byKey(splash), findsOneWidget);
      expect(find.byType(MainView), findsNothing);
      await tester.pump(StartupViewModel.splashDuration);
      await tester.pumpAndSettle();
      expect(find.byType(MainView), findsOneWidget);
      expect(find.byKey(splash), findsNothing);
      await tester.scrollUntilVisible(find.text('Heute erfassen'), 120);
      expect(find.text('Heute erfassen'), findsOneWidget);
    },
  );

  testWidgets('Closing during startup cancels the pending transition', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(animateOnboarding: false));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(StartupViewModel.splashDuration);
    expect(tester.takeException(), isNull);
  });
}
