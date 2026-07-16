import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';

abstract class MedicationRepository {
  Future<List<Medication>> getAllMedications();
  Future<Medication?> getMedicationById(String id);
  Future<void> addMedication(Medication medication);
  Future<void> updateMedication(Medication medication);
  Future<void> deleteMedication(String id);

  Future<void> logDose({
    required String medicationId,
    required DateTime scheduledTime,
    required DoseStatus status,
    String? note,
  });

  Future<List<DoseLogModel>> getLogsForDate(DateTime date);

  Future<List<DoseLogModel>> getLogsForMedication(String medicationId);

  Future<void> checkAndMarkMissedDoses(DateTime date);

  Future<double> getWeeklyAdherenceRate();

  Future<int> getWeeklyMissedCount();

  Future<void> restoreFromFirestore();
}

