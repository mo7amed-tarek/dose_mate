import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'vitals_model.g.dart';

@HiveType(typeId: 20)
enum VitalType {
  @HiveField(0)
  bloodPressure,
  @HiveField(1)
  bloodSugar,
  @HiveField(2)
  heartRate,
  @HiveField(3)
  weight,
}

@HiveType(typeId: 21)
class VitalsModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final VitalType type;

  @HiveField(2)
  final double value1; // Sys for BP, value for others

  @HiveField(3)
  final double? value2; // Dia for BP

  @HiveField(4)
  final DateTime timestamp;

  @HiveField(5)
  final String? notes;

  VitalsModel({
    String? id,
    required this.type,
    required this.value1,
    this.value2,
    required this.timestamp,
    this.notes,
  }) : id = id ?? const Uuid().v4();
}
