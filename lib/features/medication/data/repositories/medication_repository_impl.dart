import 'package:uuid/uuid.dart';
import 'package:dose_mate/features/medication/data/datasources/medication_local_data_source.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/data/models/medication_mapper.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/domain/repositories/medication_repository.dart';
import 'package:dose_mate/core/services/firestore_sync_service.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/core/services/fcm_notification_service.dart';

class MedicationRepositoryImpl implements MedicationRepository {
  final MedicationLocalDataSource _localDataSource;
  final FirestoreSyncService _firestoreSync;
  final FcmNotificationService? _fcmService;
  final _uuid = const Uuid();

  MedicationRepositoryImpl(
    this._localDataSource,
    this._firestoreSync, {
    FcmNotificationService? fcmService,
  }) : _fcmService = fcmService;

  @override
  Future<List<Medication>> getAllMedications() async {
    final models = await _localDataSource.getAllMedications();
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<Medication?> getMedicationById(String id) async {
    final model = await _localDataSource.getMedicationById(id);
    return model?.toEntity();
  }

  @override
  Future<void> addMedication(Medication medication) async {
    final model = medication.toModel();
    await _localDataSource.saveMedication(model);
    await _firestoreSync.syncMedication(model);
  }

  @override
  Future<void> updateMedication(Medication medication) async {
    final model = medication.toModel();
    await _localDataSource.updateMedication(model);
    await _firestoreSync.syncMedication(model);
  }

  @override
  Future<void> deleteMedication(String id) async {
    await _localDataSource.deleteMedication(id);
    await _firestoreSync.deleteMedication(id);
  }

  @override
  Future<void> logDose({
    required String medicationId,
    required DateTime scheduledTime,
    required DoseStatus status,
    String? note,
  }) async {
    final existing = await _localDataSource.findLogForScheduledDose(
      medicationId: medicationId,
      scheduledTime: scheduledTime,
    );
    final wasTaken = existing?.status == DoseStatus.taken;

    final log = existing != null
        ? existing.copyWith(
            status: status,
            takenAt: status == DoseStatus.taken ? DateTime.now() : null,
            note: note ?? existing.note,
          )
        : DoseLogModel(
            id: _uuid.v4(),
            medicationId: medicationId,
            scheduledTime: scheduledTime,
            takenAt: status == DoseStatus.taken ? DateTime.now() : null,
            status: status,
            note: note,
          );
    await _localDataSource.saveLog(log);

    await _firestoreSync.syncDoseLog(log);


    if (status == DoseStatus.skipped) {
      final med = await _localDataSource.getMedicationById(medicationId);
      if (med != null) {
        await _fcmService?.notifyEmergencyContacts(
          medicationName: med.name,
          actionType: 'skipped',
          time: scheduledTime,
        );
      }
    }

    if (status == DoseStatus.taken && !wasTaken) {
      final medModel = await _localDataSource.getMedicationById(medicationId);
      if (medModel != null && medModel.remainingStock > 0) {
        final med = medModel.toEntity();
        if (med.scheduleType == ScheduleType.daily) {
          for (int i = 0; i < med.doseTimes.length; i++) {
            final dt = med.doseTimes[i];
            if (dt.hour == scheduledTime.hour && dt.minute == scheduledTime.minute) {
              final notificationId = NotificationService.stableNotificationId(med.id, i);
              await NotificationService.cancelElderlyEscalation(notificationId);
              await NotificationService.cancelMedicationRetries(med.id, i);
              break;
            }
          }
        } else {
          await NotificationService.cancelAllNotificationsForMedication(med.id);
        }

        final doseToSubtract = med.doseAmount.toInt() > 0 ? med.doseAmount.toInt() : 1;
        final newStock = (med.remainingStock - doseToSubtract).clamp(0, med.totalStock);
        
        final updatedEntity = med.copyWith(remainingStock: newStock);
        final updatedModel = updatedEntity.toModel();
        await _localDataSource.updateMedication(updatedModel);
        await _firestoreSync.syncMedication(updatedModel);

        if (newStock <= 5 && med.remainingStock > 5) {
          try {
            await NotificationService.scheduleAlarmNotification(
              id: ('low_stock_${med.id}'.hashCode.abs() % 100000),
              title: '⚠️ دواء أوشك على النفاذ',
              body: 'دواء ${med.name} متبقي منه $newStock جرعة فقط. يرجى إعادة التعبئة.',
              scheduledDate: DateTime.now().add(const Duration(seconds: 5)),
              payload: med.id,
            );
          } catch (_) {}
        }
      }
    }
  }

  @override
  Future<List<DoseLogModel>> getLogsForDate(DateTime date) async {
    return _localDataSource.getLogsForDate(date);
  }

  @override
  Future<List<DoseLogModel>> getLogsForMedication(String medicationId) async {
    return _localDataSource.getLogsForMedication(medicationId);
  }

  @override
  Future<void> checkAndMarkMissedDoses(DateTime date) async {
    final now = DateTime.now();
    final dayStart = DateTime(date.year, date.month, date.day);
    if (dayStart.isAfter(DateTime(now.year, now.month, now.day))) return;

    const gracePeriod = Duration(minutes: 30);
    final models = await _localDataSource.getAllMedications();
    final existingLogs = await _localDataSource.getLogsForDate(date);
    final loggedKeys = existingLogs
        .map((l) => '${l.medicationId}_${l.scheduledTime.hour}_${l.scheduledTime.minute}')
        .toSet();

    for (final med in models) {
      if (!med.isActive) continue;
      final medEntity = med.toEntity();
      if (!medEntity.isScheduledOn(date)) continue;
      if (med.endDate != null && med.endDate!.isBefore(dayStart)) continue;
      if (med.startDate.isAfter(dayStart.add(const Duration(days: 1)).subtract(const Duration(seconds: 1)))) continue;
      if (med.endDate != null && med.endDate!.isBefore(dayStart)) continue;

      for (final dt in med.doseTimes) {
        final scheduled = DateTime(date.year, date.month, date.day, dt.hour, dt.minute);
        final logKey = '${med.id}_${dt.hour}_${dt.minute}';

        final isSameDayAsToday = dayStart.year == now.year &&
            dayStart.month == now.month &&
            dayStart.day == now.day;
        if (isSameDayAsToday && scheduled.add(gracePeriod).isAfter(now)) continue;

        if (!loggedKeys.contains(logKey)) {
          final log = DoseLogModel(
            id: _uuid.v4(),
            medicationId: med.id,
            scheduledTime: scheduled,
            status: DoseStatus.missed,
          );
          await _localDataSource.saveLog(log);
          loggedKeys.add(logKey);
          await _fcmService?.notifyEmergencyContacts(
            medicationName: med.name,
            actionType: 'missed',
            time: scheduled,
          );
        }
      }
    }
  }

  @override
  Future<double> getWeeklyAdherenceRate() async {
    final now = DateTime.now();
    final saturday = now.subtract(Duration(days: (now.weekday + 1) % 7));
    int totalTaken = 0;
    int totalLogs = 0;

    for (int i = 0; i < 7; i++) {
      final day = DateTime(saturday.year, saturday.month, saturday.day + i);
      if (day.isAfter(now)) continue;
      await checkAndMarkMissedDoses(day);
      final logs = await getLogsForDate(day);
      totalTaken += logs.where((l) => l.status == DoseStatus.taken).length;
      totalLogs += logs.length;
    }

    if (totalLogs == 0) return 0.0;
    return totalTaken / totalLogs;
  }

  @override
  Future<int> getWeeklyMissedCount() async {
    final now = DateTime.now();
    final saturday = now.subtract(Duration(days: (now.weekday + 1) % 7));
    int missed = 0;

    for (int i = 0; i < 7; i++) {
      final day = DateTime(saturday.year, saturday.month, saturday.day + i);
      if (day.isAfter(now)) continue;
      await checkAndMarkMissedDoses(day);
      final logs = await getLogsForDate(day);
      missed += logs.where((l) => l.status == DoseStatus.missed).length;
    }

    return missed;
  }

  @override
  Future<void> restoreFromFirestore() async {
    final meds = await _firestoreSync.restoreMedications();
    for (final med in meds) {
      await _localDataSource.saveMedication(med);
    }
    final logs = await _firestoreSync.restoreDoseLogs();
    for (final log in logs) {
      await _localDataSource.saveLog(log);
    }
  }
}

