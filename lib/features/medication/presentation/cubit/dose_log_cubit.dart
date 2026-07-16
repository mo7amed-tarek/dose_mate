import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/core/services/fcm_notification_service.dart';
import 'package:dose_mate/core/utils/error_messages.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/domain/repositories/medication_repository.dart';
import 'dose_log_state.dart';

class DoseLogCubit extends Cubit<DoseLogState> {
  final MedicationRepository _repository;
  final FcmNotificationService? _fcmService;
  DateTime _currentDate = DateTime.now();
  final Map<String, DateTime> _snoozedDoses = {};
  Box? _snoozeBox;

  DoseLogCubit(this._repository, {FcmNotificationService? fcmService})
      : _fcmService = fcmService,
        super(DoseLogInitial()) {
    _initSnoozeBox();
  }

  Future<void> _initSnoozeBox() async {
    try {
      _snoozeBox = await Hive.openBox('snoozed_doses');
      _loadSnoozedDoses();
    } catch (_) {}
  }

  void _loadSnoozedDoses() {
    if (_snoozeBox == null) return;
    final now = DateTime.now();
    for (final key in _snoozeBox!.keys) {
      final raw = _snoozeBox!.get(key) as String?;
      if (raw == null) continue;
      try {
        final time = DateTime.parse(raw);
        if (time.add(const Duration(minutes: 2)).isAfter(now)) {
          _snoozedDoses[key as String] = time;
        } else {
          _snoozeBox!.delete(key);
        }
      } catch (_) {
        _snoozeBox!.delete(key);
      }
    }
  }

  DateTime get currentDate => _currentDate;

  Map<String, DateTime> get snoozedDoses {
    _cleanupExpiredSnoozes();
    return Map.unmodifiable(_snoozedDoses);
  }

  void _cleanupExpiredSnoozes() {
    final now = DateTime.now();
    final expired = <String>[];
    _snoozedDoses.removeWhere((key, time) {
      if (time.add(const Duration(minutes: 2)).isBefore(now)) {
        expired.add(key);
        return true;
      }
      return false;
    });
    if (_snoozeBox != null && expired.isNotEmpty) {
      _snoozeBox!.deleteAll(expired);
    }
  }

  Future<void> loadLogsForDate(DateTime date) async {
    _cleanupExpiredSnoozes();
    _currentDate = DateTime(date.year, date.month, date.day);
    emit(DoseLogLoading());
    try {
      await _repository.checkAndMarkMissedDoses(_currentDate);
      final logs = await _repository.getLogsForDate(_currentDate);
      emit(DoseLogLoaded(logs));
    } catch (e) {
      emit(DoseLogError('فشل تحميل السجلات: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> logDose({
    required String medicationId,
    required DateTime scheduledTime,
    required DoseStatus status,
    String? note,
  }) async {
    _removeSnoozedEntries(medicationId);
    try {
      await _repository.logDose(
        medicationId: medicationId,
        scheduledTime: scheduledTime,
        status: status,
        note: note,
      );
      await loadLogsForDate(_currentDate);
    } catch (e) {
      emit(DoseLogError('فشل تسجيل الجرعة: ${AppErrorMessages.fromException(e)}'));
    }
  }

  void _removeSnoozedEntries(String medicationId) {
    final toRemove = _snoozedDoses.keys
        .where((key) => key.startsWith('${medicationId}_'))
        .toList();
    _snoozedDoses.removeWhere((key, _) => toRemove.contains(key));
    if (_snoozeBox != null && toRemove.isNotEmpty) {
      _snoozeBox!.deleteAll(toRemove);
    }
  }

  Future<Map<String, double>> getWeeklyAdherence() async {
    final Map<String, double> weekData = {};
    final now = DateTime.now();
    const arabicDays = [
      'السبت',
      'الأحد',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
    ];
    final saturday = now.subtract(Duration(days: (now.weekday + 1) % 7));
    for (int i = 0; i < 7; i++) {
      final day = DateTime(saturday.year, saturday.month, saturday.day + i);
      await _repository.checkAndMarkMissedDoses(day);
      final logs = await _repository.getLogsForDate(day);
      if (logs.isEmpty) {
        if (day.isAfter(now)) {
          weekData[arabicDays[i]] = -1;
        } else {
          weekData[arabicDays[i]] = 0.0;
        }
      } else {
        final taken = logs.where((l) => l.status == DoseStatus.taken).length;
        weekData[arabicDays[i]] = taken / logs.length;
      }
    }
    return weekData;
  }

  Future<double> getWeeklyAdherenceRate() => _repository.getWeeklyAdherenceRate();

  Future<int> getWeeklyMissedCount() => _repository.getWeeklyMissedCount();

  Future<List<DoseLogModel>> getLogsForDate(DateTime date) =>
      _repository.getLogsForDate(date);

  Future<int> getConsecutiveDays() async {
    int streak = 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Check if user has any active medications
    final meds = await _repository.getAllMedications();
    final hasActiveMeds = meds.any((m) => m.isActive && !m.isExpired);
    if (!hasActiveMeds) return 0;

    for (int i = 0; i < 365; i++) {
      final day = today.subtract(Duration(days: i));
      await _repository.checkAndMarkMissedDoses(day);
      final logs = await _repository.getLogsForDate(day);

      if (logs.isEmpty) {
        // No scheduled doses for this day - doesn't break or add to streak
        continue;
      }

      final allTaken = logs.every((l) => l.status == DoseStatus.taken);
      if (allTaken) {
        streak++;
      } else {
        break;
      }
    }

    return streak;
  }

  Future<void> snoozeNotification({
    required String medicationId,
    required String medicationName,
    required DateTime originalScheduledTime,
  }) async {
    final snoozeTime = DateTime.now().add(const Duration(minutes: 10));
    final notificationId = ('snooze_$medicationId'.hashCode.abs() % 100000);

    final key = '${medicationId}_${originalScheduledTime.hour}_${originalScheduledTime.minute}';
    _snoozedDoses[key] = snoozeTime;
    if (_snoozeBox != null) {
      try { _snoozeBox!.put(key, snoozeTime.toIso8601String()); } catch (_) {}
    }

    try {
      await NotificationService.scheduleAlarmNotification(
        id: notificationId,
        title: '💊 تذكير - حان موعد جرعتك',
        body: 'تم تأجيل جرعة $medicationName - حان الوقت الآن!',
        scheduledDate: snoozeTime,
        payload: medicationId,
      );
      await NotificationService.updateNextAlarmTime(snoozeTime);
      await _fcmService?.notifyEmergencyContacts(
        medicationName: medicationName,
        actionType: 'snoozed',
        time: originalScheduledTime,
      );
    } catch (_) {}
  }
}

