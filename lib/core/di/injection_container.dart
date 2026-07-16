import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:dose_mate/core/services/fcm_notification_service.dart';
import 'package:dose_mate/core/services/firestore_sync_service.dart';
import 'package:dose_mate/core/services/incoming_notification_listener.dart';
import 'package:dose_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:dose_mate/features/auth/domain/repositories/auth_repository.dart';
import 'package:dose_mate/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';

import 'package:dose_mate/core/di/hive_boxes.dart';

import 'package:dose_mate/features/medication/data/datasources/medication_local_data_source.dart';
import 'package:dose_mate/features/medication/data/repositories/medication_repository_impl.dart';

import 'package:dose_mate/features/medication/domain/repositories/medication_repository.dart';
import 'package:dose_mate/features/medication/domain/usecases/medication_usecases.dart';

import 'package:dose_mate/features/medication/presentation/cubit/dose_log_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_cubit.dart';
import 'package:dose_mate/features/emergency/presentation/cubit/emergency_contact_cubit.dart';
import 'package:dose_mate/features/vitals/data/models/vitals_model.dart';
import 'package:dose_mate/features/vitals/presentation/cubit/vitals_cubit.dart';

final GetIt sl = GetIt.instance;

/// Initialize all dependencies
Future<void> initDependencies() async {
  // =========================
  // Hive
  // =========================

  Hive.registerAdapter(MedicationFormAdapter());
  Hive.registerAdapter(DoseUnitAdapter());
  Hive.registerAdapter(DoseTimeAdapter());
  Hive.registerAdapter(MedicationModelAdapter());
  Hive.registerAdapter(ScheduleTypeAdapter());

  Hive.registerAdapter(DoseStatusAdapter());
  Hive.registerAdapter(DoseLogModelAdapter());

  Hive.registerAdapter(UserSettingsModelAdapter());
  Hive.registerAdapter(EmergencyContactAdapter());

  Hive.registerAdapter(VitalTypeAdapter());
  Hive.registerAdapter(VitalsModelAdapter());

  await HiveBoxes.medications.open<MedicationModel>();
  await HiveBoxes.doseLogs.open<DoseLogModel>();
  await HiveBoxes.userSettings.open<UserSettingsModel>();
  await HiveBoxes.emergencyContacts.open<EmergencyContact>();
  await HiveBoxes.vitalsLogs.open<VitalsModel>();

  // =========================
  // Data Sources
  // =========================

  sl.registerLazySingleton<MedicationLocalDataSource>(
    () => MedicationLocalDataSourceImpl(),
  );

  // =========================
  // Services
  // =========================

  sl.registerLazySingleton<FirestoreSyncService>(
    () => FirestoreSyncService(),
  );

  sl.registerLazySingleton<FcmNotificationService>(
    () => FcmNotificationService(sl<FirestoreSyncService>()),
  );

  sl.registerLazySingleton<IncomingNotificationListener>(
    () => IncomingNotificationListener(sl<FirestoreSyncService>()),
  );

  // =========================
  // Repositories
  // =========================

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(),
  );

  sl.registerLazySingleton<MedicationRepository>(
    () => MedicationRepositoryImpl(
      sl<MedicationLocalDataSource>(),
      sl<FirestoreSyncService>(),
      fcmService: sl<FcmNotificationService>(),
    ),
  );

  // =========================
  // Use Cases
  // =========================

  sl.registerLazySingleton(
    () => GetAllMedicationsUseCase(sl<MedicationRepository>()),
  );

  sl.registerLazySingleton(
    () => AddMedicationUseCase(sl<MedicationRepository>()),
  );

  sl.registerLazySingleton(
    () => UpdateMedicationUseCase(sl<MedicationRepository>()),
  );

  sl.registerLazySingleton(
    () => DeleteMedicationUseCase(sl<MedicationRepository>()),
  );

  // =========================
  // Cubits
  // =========================

  sl.registerFactory(
    () => AuthCubit(
      sl<AuthRepository>(),
      sl<MedicationRepository>(),
      sl<FirestoreSyncService>(),
      sl<IncomingNotificationListener>(),
    ),
  );

  sl.registerFactory(
    () => MedicationCubit(
      getAllMedications: sl<GetAllMedicationsUseCase>(),
      addMedication: sl<AddMedicationUseCase>(),
      updateMedication: sl<UpdateMedicationUseCase>(),
      deleteMedication: sl<DeleteMedicationUseCase>(),
    ),
  );

  sl.registerFactory(() => DoseLogCubit(sl<MedicationRepository>(), fcmService: sl<FcmNotificationService>()));
  sl.registerFactory(() => EmergencyContactCubit());
  sl.registerFactory(() => VitalsCubit(sl<FirestoreSyncService>()));
}

