import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';

extension MedicationModelMapper on MedicationModel {
  Medication toEntity() {
    return Medication(
      id: id,
      name: name,
      form: form,
      doseAmount: doseAmount,
      doseUnit: doseUnit,
      doseTimes: doseTimes,
      startDate: startDate,
      endDate: endDate,
      totalStock: totalStock,
      remainingStock: remainingStock,
      notes: notes,
      isActive: isActive,
      createdAt: createdAt,
      scheduleType: scheduleType,
      daysOfWeek: daysOfWeek,
      intervalDays: intervalDays,
      monthlyDay: monthlyDay,
      colorHex: colorHex,
      imagePath: imagePath,
    );
  }
}

extension MedicationMapper on Medication {
  MedicationModel toModel() {
    return MedicationModel(
      id: id,
      name: name,
      form: form,
      doseAmount: doseAmount,
      doseUnit: doseUnit,
      doseTimes: doseTimes,
      startDate: startDate,
      endDate: endDate,
      totalStock: totalStock,
      remainingStock: remainingStock,
      notes: notes,
      isActive: isActive,
      createdAt: createdAt,
      scheduleType: scheduleType,
      daysOfWeek: daysOfWeek,
      intervalDays: intervalDays,
      monthlyDay: monthlyDay,
      colorHex: colorHex,
      imagePath: imagePath,
    );
  }
}

