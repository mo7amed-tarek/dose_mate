import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/core/utils/error_messages.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/domain/usecases/medication_usecases.dart';
import 'medication_state.dart';

class MedicationCubit extends Cubit<MedicationState> {
  final GetAllMedicationsUseCase _getAll;
  final AddMedicationUseCase _add;
  final UpdateMedicationUseCase _update;
  final DeleteMedicationUseCase _delete;
  final _uuid = const Uuid();

  MedicationCubit({
    required GetAllMedicationsUseCase getAllMedications,
    required AddMedicationUseCase addMedication,
    required UpdateMedicationUseCase updateMedication,
    required DeleteMedicationUseCase deleteMedication,
  })  : _getAll = getAllMedications,
        _add = addMedication,
        _update = updateMedication,
        _delete = deleteMedication,
        super(MedicationLoading());

  Future<void> loadMedications() async {
    emit(MedicationLoading());
    try {
      final medications = await _getAll();
      emit(MedicationLoaded(medications));
    } catch (e) {
      emit(MedicationError('فشل تحميل الأدوية: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> addMedication({
    required String name,
    required MedicationForm form,
    required double doseAmount,
    required DoseUnit doseUnit,
    required List<DoseTime> doseTimes,
    required DateTime startDate,
    DateTime? endDate,
    required int totalStock,
    String? notes,
    ScheduleType scheduleType = ScheduleType.daily,
    List<int>? daysOfWeek,
    int? intervalDays,
    int? monthlyDay,
    String colorHex = '#14B8A6',
    String? imagePath,
  }) async {
    try {
      final medication = Medication(
        id: _uuid.v4(),
        name: name,
        form: form,
        doseAmount: doseAmount,
        doseUnit: doseUnit,
        doseTimes: doseTimes,
        startDate: startDate,
        endDate: endDate,
        totalStock: totalStock,
        remainingStock: totalStock,
        notes: notes,
        isActive: true,
        createdAt: DateTime.now(),
        scheduleType: scheduleType,
        daysOfWeek: daysOfWeek,
        intervalDays: intervalDays,
        monthlyDay: monthlyDay,
        colorHex: colorHex,
        imagePath: imagePath,
      );

      await _add(medication);

      await NotificationService.scheduleMedicationNotifications(medication);

      final updated = await _getAll();
      emit(MedicationSuccess('تم إضافة الدواء بنجاح ✓', updated));
    } catch (e) {
      emit(MedicationError('فشل إضافة الدواء: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> updateMedication(Medication medication) async {
    try {
      await NotificationService.cancelMedicationNotifications(medication);
      if (medication.isActive && !medication.isExpired) {
        await NotificationService.scheduleMedicationNotifications(medication);
      }

      await _update(medication);
      final updated = await _getAll();
      emit(MedicationSuccess('تم تعديل الدواء بنجاح ✓', updated));
    } catch (e) {
      emit(MedicationError('فشل تعديل الدواء: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> deleteMedication(String id) async {
    try {
      final allMeds = await _getAll();
      final med = allMeds.where((m) => m.id == id).firstOrNull;
      if (med != null) {
        await NotificationService.cancelMedicationNotifications(med);
      }

      await _delete(id);
      final updated = await _getAll();
      emit(MedicationSuccess('تم حذف الدواء ✓', updated));
    } catch (e) {
      emit(MedicationError('فشل حذف الدواء: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> toggleMedicationStatus(Medication medication) async {
    await updateMedication(medication.copyWith(isActive: !medication.isActive));
  }
}

