import 'package:dose_mate/features/vitals/data/models/vitals_model.dart';

abstract class VitalsState {}

class VitalsInitial extends VitalsState {}
class VitalsLoading extends VitalsState {}
class VitalsLoaded extends VitalsState {
  final List<VitalsModel> vitals;
  VitalsLoaded(this.vitals);
}
class VitalsError extends VitalsState {
  final String message;
  VitalsError(this.message);
}
