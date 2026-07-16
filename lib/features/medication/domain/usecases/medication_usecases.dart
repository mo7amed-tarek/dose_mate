import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/domain/repositories/medication_repository.dart';

class GetAllMedicationsUseCase {
  final MedicationRepository _repository;
  GetAllMedicationsUseCase(this._repository);

  Future<List<Medication>> call() => _repository.getAllMedications();
}

class AddMedicationUseCase {
  final MedicationRepository _repository;
  AddMedicationUseCase(this._repository);

  Future<void> call(Medication medication) => _repository.addMedication(medication);
}

class UpdateMedicationUseCase {
  final MedicationRepository _repository;
  UpdateMedicationUseCase(this._repository);

  Future<void> call(Medication medication) => _repository.updateMedication(medication);
}

class DeleteMedicationUseCase {
  final MedicationRepository _repository;
  DeleteMedicationUseCase(this._repository);

  Future<void> call(String id) => _repository.deleteMedication(id);
}
