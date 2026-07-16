import 'package:hive/hive.dart';

part 'medication_model.g.dart';

@HiveType(typeId: 0)
enum MedicationForm {
  @HiveField(0)
  tablet,
  @HiveField(1)
  syrup,
  @HiveField(2)
  injection,
  @HiveField(3)
  cream,
  @HiveField(4)
  drops,
  @HiveField(5)
  inhaler,
}

@HiveType(typeId: 1)
enum DoseUnit {
  @HiveField(0)
  mg,
  @HiveField(1)
  ml,
  @HiveField(2)
  unit,
  @HiveField(3)
  tablet,
}

@HiveType(typeId: 6)
enum ScheduleType {
  @HiveField(0)
  daily,
  @HiveField(1)
  weekly,
  @HiveField(2)
  interval,
  @HiveField(3)
  monthly,
}

@HiveType(typeId: 2)
class DoseTime {
  @HiveField(0)
  final int hour;

  @HiveField(1)
  final int minute;

  @HiveField(2)
  final String label;

  const DoseTime({
    required this.hour,
    required this.minute,
    required this.label,
  });

  String get displayTime {
    final m = minute.toString().padLeft(2, '0');
    final suffix = hour < 12 ? 'ص' : 'م';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '${displayHour.toString().padLeft(2, '0')}:$m $suffix';
  }
}

@HiveType(typeId: 3)
class MedicationModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final MedicationForm form;

  @HiveField(3)
  final double doseAmount;

  @HiveField(4)
  final DoseUnit doseUnit;

  @HiveField(5)
  final List<DoseTime> doseTimes;

  @HiveField(6)
  final DateTime startDate;

  @HiveField(7)
  final DateTime? endDate;

  @HiveField(8)
  final int totalStock;

  @HiveField(9)
  final int remainingStock;

  @HiveField(10)
  final String? notes;

  @HiveField(11)
  final bool isActive;

  @HiveField(12)
  final DateTime createdAt;

  @HiveField(13)
  final String colorHex;

  @HiveField(14)
  final String? imagePath;

  @HiveField(15)
  final ScheduleType scheduleType;

  @HiveField(16)
  final List<int>? daysOfWeek;

  @HiveField(17)
  final int? intervalDays;

  @HiveField(18)
  final int? monthlyDay;

  const MedicationModel({
    required this.id,
    required this.name,
    required this.form,
    required this.doseAmount,
    required this.doseUnit,
    required this.doseTimes,
    required this.startDate,
    this.endDate,
    required this.totalStock,
    required this.remainingStock,
    this.notes,
    required this.isActive,
    required this.createdAt,
    this.scheduleType = ScheduleType.daily,
    this.daysOfWeek,
    this.intervalDays,
    this.monthlyDay,
    this.colorHex = '#14B8A6',
    this.imagePath,
  });

  MedicationModel copyWith({
    String? id,
    String? name,
    MedicationForm? form,
    double? doseAmount,
    DoseUnit? doseUnit,
    List<DoseTime>? doseTimes,
    DateTime? startDate,
    DateTime? endDate,
    int? totalStock,
    int? remainingStock,
    String? notes,
    bool? isActive,
    DateTime? createdAt,
    ScheduleType? scheduleType,
    List<int>? daysOfWeek,
    int? intervalDays,
    int? monthlyDay,
    String? colorHex,
    String? imagePath,
  }) {
    return MedicationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      form: form ?? this.form,
      doseAmount: doseAmount ?? this.doseAmount,
      doseUnit: doseUnit ?? this.doseUnit,
      doseTimes: doseTimes ?? this.doseTimes,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalStock: totalStock ?? this.totalStock,
      remainingStock: remainingStock ?? this.remainingStock,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      scheduleType: scheduleType ?? this.scheduleType,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      intervalDays: intervalDays ?? this.intervalDays,
      monthlyDay: monthlyDay ?? this.monthlyDay,
      colorHex: colorHex ?? this.colorHex,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}

