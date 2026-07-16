import 'package:hive_flutter/hive_flutter.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';

import 'package:dose_mate/core/di/hive_boxes.dart';

abstract class MedicationLocalDataSource {
  Future<List<MedicationModel>> getAllMedications();
  Future<MedicationModel?> getMedicationById(String id);
  Future<void> saveMedication(MedicationModel medication);
  Future<void> deleteMedication(String id);
  Future<void> updateMedication(MedicationModel medication);

  Future<List<DoseLogModel>> getLogsForMedication(String medicationId);
  Future<List<DoseLogModel>> getLogsForDate(DateTime date);
  Future<DoseLogModel?> findLogForScheduledDose({
    required String medicationId,
    required DateTime scheduledTime,
  });
  Future<void> saveLog(DoseLogModel log);
  Future<void> deleteLog(String logId);
}

class MedicationLocalDataSourceImpl implements MedicationLocalDataSource {
  Box<MedicationModel> get _medsBox => Hive.box<MedicationModel>(HiveBoxes.medications.name);
  Box<DoseLogModel> get _logsBox => Hive.box<DoseLogModel>(HiveBoxes.doseLogs.name);


  @override
  Future<List<MedicationModel>> getAllMedications() async {
    final meds = _medsBox.values.toList();
    meds.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return meds;
  }

  @override
  Future<MedicationModel?> getMedicationById(String id) async {
    return _medsBox.get(id);
  }

  @override
  Future<void> saveMedication(MedicationModel medication) async {
    await _medsBox.put(medication.id, medication);
  }

  @override
  Future<void> updateMedication(MedicationModel medication) async {
    await _medsBox.put(medication.id, medication);
  }

  @override
  Future<void> deleteMedication(String id) async {
    await _medsBox.delete(id);
    final logsToDelete = _logsBox.values
        .where((log) => log.medicationId == id)
        .map((log) => log.id)
        .toList();
    await _logsBox.deleteAll(logsToDelete);
  }


  @override
  Future<List<DoseLogModel>> getLogsForMedication(String medicationId) async {
    return _logsBox.values
        .where((log) => log.medicationId == medicationId)
        .toList()
      ..sort((a, b) => b.scheduledTime.compareTo(a.scheduledTime));
  }

  @override
  Future<List<DoseLogModel>> getLogsForDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _logsBox.values
        .where((log) =>
            log.scheduledTime.isAfter(startOfDay) &&
            log.scheduledTime.isBefore(endOfDay))
        .toList()
      ..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
  }

  @override
  Future<DoseLogModel?> findLogForScheduledDose({
    required String medicationId,
    required DateTime scheduledTime,
  }) async {
    for (final log in _logsBox.values) {
      if (log.medicationId != medicationId) continue;
      if (log.scheduledTime.year != scheduledTime.year ||
          log.scheduledTime.month != scheduledTime.month ||
          log.scheduledTime.day != scheduledTime.day ||
          log.scheduledTime.hour != scheduledTime.hour ||
          log.scheduledTime.minute != scheduledTime.minute) {
        continue;
      }
      return log;
    }
    return null;
  }

  @override
  Future<void> saveLog(DoseLogModel log) async {
    await _logsBox.put(log.id, log);
  }

  @override
  Future<void> deleteLog(String logId) async {
    await _logsBox.delete(logId);
  }
}

