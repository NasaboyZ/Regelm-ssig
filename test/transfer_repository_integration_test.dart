import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:regelmaessig/models/day_entry.dart';
import 'package:regelmaessig/models/mlqr_camera_frame.dart';
import 'package:regelmaessig/repositories/tracking_repository.dart';
import 'package:regelmaessig/services/mlqr_decoder_service.dart';
import 'package:regelmaessig/services/mlqr_transfer_service.dart';
import 'package:regelmaessig/services/tracking_storage.dart';
import 'package:regelmaessig/viewmodels/transfer_receive_view_model.dart';
import 'package:regelmaessig/views/transfer/transfer_flow_view.dart';
import 'package:regelmaessig/views/transfer/transfer_receive_view.dart';

import 'support/fake_mlqr_camera.dart';

class MemoryTrackingStorage implements TrackingStorage {
  MemoryTrackingStorage(this.value);
  TrackingSnapshot value;

  @override
  Future<TrackingSnapshot> read() async => value;

  @override
  Future<void> write(TrackingSnapshot snapshot) async => value = snapshot;

  @override
  Future<void> clear() async => value = TrackingSnapshot();
}

void main() {
  testWidgets(
    'Receive starts on role selection and a confirmed import returns to the app',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final sourceSnapshot = TrackingSnapshot(
        days: {
          DateTime(2026, 10, 15): DayEntry(
            date: DateTime(2026, 10, 15),
            note: 'Eintrag vom 15.',
          ),
        },
      );
      final transfer = MlqrTransferService();
      final sequence = (await tester.runAsync(
        () => transfer.encodeEncryptedSnapshot(
          sourceSnapshot,
          passphrase: 'local test passphrase',
          transferId: 'integration-transfer',
          chunkSize: 5,
        ),
      ))!;
      final protectedSequence = (await tester.runAsync(
        () => transfer.encodeUnencryptedSnapshotForDevelopment(
          sourceSnapshot,
          transferId: 'rejected-plaintext',
        ),
      ))!;
      final decoder = const MlqrDecoderService();
      final protectedCode = protectedSequence.codes.first;
      final protectedFrame = decoder.decodeRaster(
        protectedCode.raster,
        opticalLayerCount: protectedCode.opticalLayerCount,
      );
      final decoded = [
        for (final code in sequence.codes)
          decoder.decodeRaster(
            code.raster,
            opticalLayerCount: code.opticalLayerCount,
          ),
      ];
      final storage = MemoryTrackingStorage(TrackingSnapshot());
      final repository = TrackingRepository(storage);
      final camera = FakeMlqrCamera();
      var index = 0;
      var frames = [protectedFrame];
      bool? imported;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  imported = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => TransferFlowView(
                        repository: repository,
                        receiver: (confirm) => TransferReceiveViewModel(
                          source: camera,
                          repository: repository,
                          confirmImport: confirm,
                          requestPassphrase: () async =>
                              'local test passphrase',
                          decode: (_) async => frames[index++],
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Datenübertragung öffnen'),
              ),
            ),
          ),
        ),
      );

      Future<void> tap(String label) async {
        final button = find.text(label);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tap('Datenübertragung öffnen');
      expect(camera.starts, 0);
      await tap('Weiter');
      expect(camera.starts, 0);
      await tap('Daten empfangen');
      expect(find.byType(TextField), findsNothing);
      expect(camera.starts, 1);
      expect(find.byType(TransferReceiveView), findsOneWidget);
      expect(find.text('Daten senden'), findsNothing);

      await tap('Zur Rollenauswahl');
      expect(find.text('Was möchtest du tun?'), findsOneWidget);
      expect(camera.stops, 2);
      await tap('Daten empfangen');
      expect(camera.starts, 2);

      Future<void> scanSequenceUntil(String label) async {
        index = 0;
        for (final _ in frames) {
          camera.onFrame!(
            MlqrCameraFrame(
              width: 1,
              height: 1,
              format: MlqrCameraFormat.bgra8888,
              planes: [
                MlqrCameraPlane([0, 0, 0, 255], 4, 4),
              ],
            ),
          );
          await tester.pump();
        }
        for (var i = 0; i < 30 && find.text(label).evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
      }

      await scanSequenceUntil('Erneut versuchen');
      expect(repository.snapshot.days, isEmpty);
      frames = decoded;
      await tap('Erneut versuchen');
      expect(find.byType(TextField), findsNothing);
      expect(camera.starts, 3);
      await scanSequenceUntil('Code erkannt');
      expect(find.text('Code erkannt'), findsOneWidget);
      expect(repository.snapshot.days, isEmpty);
      await tap('Daten übernehmen');

      expect(
        repository.snapshot.days[DateTime(2026, 10, 15)]?.note,
        'Eintrag vom 15.',
      );
      expect(imported, isTrue);
      expect(find.text('Datenübertragung öffnen'), findsOneWidget);
    },
  );
}
