import 'package:dose_mate/core/models/user_settings_model.dart';

abstract class EmergencyContactState {}

class EmergencyContactInitial extends EmergencyContactState {}
class EmergencyContactLoading extends EmergencyContactState {}
class EmergencyContactLoaded extends EmergencyContactState {
  final List<EmergencyContact> contacts;
  EmergencyContactLoaded(this.contacts);
}
class EmergencyContactError extends EmergencyContactState {
  final String message;
  EmergencyContactError(this.message);
}
