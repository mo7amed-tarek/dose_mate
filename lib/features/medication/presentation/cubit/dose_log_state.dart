import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';

abstract class DoseLogState {}

class DoseLogInitial extends DoseLogState {}

class DoseLogLoading extends DoseLogState {}

class DoseLogLoaded extends DoseLogState {
  final List<DoseLogModel> logs;
  DoseLogLoaded(this.logs);

  int get takenCount => logs.where((l) => l.status == DoseStatus.taken).length;

  int get missedCount => logs.where((l) => l.status == DoseStatus.missed).length;

  int get skippedCount => logs.where((l) => l.status == DoseStatus.skipped).length;

  double get adherenceRate =>
      logs.isEmpty ? 0.0 : takenCount / logs.length;
}

class DoseLogError extends DoseLogState {
  final String message;
  DoseLogError(this.message);
}

