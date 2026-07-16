import 'package:hive/hive.dart';

part 'dose_log_model.g.dart';

@HiveType(typeId: 4)
enum DoseStatus {
  @HiveField(0)
  taken,

  @HiveField(1)
  skipped,

  @HiveField(2)
  missed,
}

@HiveType(typeId: 5)
class DoseLogModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String medicationId;

  @HiveField(2)
  final DateTime scheduledTime;

  @HiveField(3)
  final DateTime? takenAt;

  @HiveField(4)
  final DoseStatus status;

  @HiveField(5)
  final String? note;

  const DoseLogModel({
    required this.id,
    required this.medicationId,
    required this.scheduledTime,
    this.takenAt,
    required this.status,
    this.note,
  });

  DoseLogModel copyWith({
    String? id,
    String? medicationId,
    DateTime? scheduledTime,
    DateTime? takenAt,
    DoseStatus? status,
    String? note,
  }) {
    return DoseLogModel(
      id: id ?? this.id,
      medicationId: medicationId ?? this.medicationId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      takenAt: takenAt ?? this.takenAt,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }
}

