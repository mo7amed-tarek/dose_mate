import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';

class UpcomingDose {
  final Medication medication;
  final DoseTime doseTime;
  final DateTime scheduledDateTime;
  final bool isSnoozed;

  UpcomingDose({
    required this.medication,
    required this.doseTime,
    required this.scheduledDateTime,
    this.isSnoozed = false,
  });
}
