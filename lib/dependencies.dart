import 'package:get_it/get_it.dart';

import 'repositories/tracking_repository.dart';
import 'services/appointment_reminders.dart';
import 'services/sqlcipher_tracking_storage.dart';
import 'services/tracking_storage.dart';
import 'services/cycle_calculation_service.dart';

void configureDependencies({TrackingStorage? trackingStorage}) {
  final services = GetIt.instance;
  if (services.isRegistered<TrackingRepository>()) return;
  services.registerSingleton<CycleCalculationService>(
    const CycleCalculationService(),
  );
  services.registerLazySingleton<TrackingStorage>(
    () => trackingStorage ?? SqlCipherTrackingStorage.device(),
    dispose: (storage) async {
      if (trackingStorage == null && storage is SqlCipherTrackingStorage) {
        await storage.close();
      }
    },
  );
  services.registerLazySingleton<TrackingRepository>(
    () => TrackingRepository(services<TrackingStorage>()),
    dispose: (repository) => repository.dispose(),
  );
  services.registerLazySingleton<AppointmentReminders>(
    LocalAppointmentReminders.new,
  );
}
