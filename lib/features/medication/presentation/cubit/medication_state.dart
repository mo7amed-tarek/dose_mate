import 'package:dose_mate/features/medication/domain/entities/medication.dart';

abstract class MedicationState {}

class MedicationLoading extends MedicationState {}

class MedicationLoaded extends MedicationState {
  final List<Medication> medications;
  MedicationLoaded(this.medications);

  List<Medication> get active =>
      medications.where((m) => m.isActive && !m.isExpired).toList();

  List<Medication> get finished =>
      medications.where((m) => !m.isActive || m.isExpired).toList();
}

class MedicationError extends MedicationState {
  final String message;
  MedicationError(this.message);
}

class MedicationSuccess extends MedicationState {
  final String message;
  final List<Medication> medications;
  MedicationSuccess(this.message, this.medications);
}

