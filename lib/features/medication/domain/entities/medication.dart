import 'package:dose_mate/features/medication/data/models/medication_model.dart';

class Medication {
  final String id;
  final String name;
  final MedicationForm form;
  final double doseAmount;
  final DoseUnit doseUnit;
  final List<DoseTime> doseTimes;
  final DateTime startDate;
  final DateTime? endDate;
  final int totalStock;
  final int remainingStock;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final String colorHex;
  final String? imagePath;
  final ScheduleType scheduleType;
  final List<int>? daysOfWeek;
  final int? intervalDays;
  final int? monthlyDay;

  const Medication({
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

  double get stockPercentage =>
      totalStock > 0 ? remainingStock / totalStock : 0.0;

  bool get isLowStock => stockPercentage < 0.2;

  bool get isExpired =>
      endDate != null && endDate!.isBefore(DateTime.now());

  bool isScheduledOn(DateTime date) {
    if (startDate.isAfter(date)) return false;
    if (endDate != null && endDate!.isBefore(date)) return false;
    switch (scheduleType) {
      case ScheduleType.daily:
        return true;
      case ScheduleType.weekly:
        if (daysOfWeek == null || daysOfWeek!.isEmpty) return true;
        return daysOfWeek!.contains(date.weekday);
      case ScheduleType.interval:
        if (intervalDays == null || intervalDays! <= 0) return true;
        final daysSinceStart = date.difference(startDate).inDays;
        return daysSinceStart >= 0 && daysSinceStart % intervalDays! == 0;
      case ScheduleType.monthly:
        if (monthlyDay == null) return true;
        return date.day == monthlyDay;
    }
  }

  bool get isScheduledToday => isScheduledOn(DateTime.now());

  Medication copyWith({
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
    return Medication(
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

