// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'medication_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DoseTimeAdapter extends TypeAdapter<DoseTime> {
  @override
  final int typeId = 2;

  @override
  DoseTime read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DoseTime(
      hour: fields[0] as int,
      minute: fields[1] as int,
      label: fields[2] as String,
    );
  }

  @override
  void write(BinaryWriter writer, DoseTime obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.hour)
      ..writeByte(1)
      ..write(obj.minute)
      ..writeByte(2)
      ..write(obj.label);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DoseTimeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class MedicationModelAdapter extends TypeAdapter<MedicationModel> {
  @override
  final int typeId = 3;

  @override
  MedicationModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MedicationModel(
      id: fields[0] as String,
      name: fields[1] as String,
      form: fields[2] as MedicationForm,
      doseAmount: fields[3] as double,
      doseUnit: fields[4] as DoseUnit,
      doseTimes: (fields[5] as List).cast<DoseTime>(),
      startDate: fields[6] as DateTime,
      endDate: fields[7] as DateTime?,
      totalStock: fields[8] as int,
      remainingStock: fields[9] as int,
      notes: fields[10] as String?,
      isActive: fields[11] as bool,
      createdAt: fields[12] as DateTime,
      colorHex: fields[13] as String,
      imagePath: fields[14] as String?,
      scheduleType: fields[15] as ScheduleType? ?? ScheduleType.daily,
      daysOfWeek: (fields[16] as List?)?.cast<int>(),
      intervalDays: fields[17] as int?,
      monthlyDay: fields[18] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, MedicationModel obj) {
    writer
      ..writeByte(19)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.form)
      ..writeByte(3)
      ..write(obj.doseAmount)
      ..writeByte(4)
      ..write(obj.doseUnit)
      ..writeByte(5)
      ..write(obj.doseTimes)
      ..writeByte(6)
      ..write(obj.startDate)
      ..writeByte(7)
      ..write(obj.endDate)
      ..writeByte(8)
      ..write(obj.totalStock)
      ..writeByte(9)
      ..write(obj.remainingStock)
      ..writeByte(10)
      ..write(obj.notes)
      ..writeByte(11)
      ..write(obj.isActive)
      ..writeByte(12)
      ..write(obj.createdAt)
      ..writeByte(13)
      ..write(obj.colorHex)
      ..writeByte(14)
      ..write(obj.imagePath)
      ..writeByte(15)
      ..write(obj.scheduleType)
      ..writeByte(16)
      ..write(obj.daysOfWeek)
      ..writeByte(17)
      ..write(obj.intervalDays)
      ..writeByte(18)
      ..write(obj.monthlyDay);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MedicationModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class MedicationFormAdapter extends TypeAdapter<MedicationForm> {
  @override
  final int typeId = 0;

  @override
  MedicationForm read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return MedicationForm.tablet;
      case 1:
        return MedicationForm.syrup;
      case 2:
        return MedicationForm.injection;
      case 3:
        return MedicationForm.cream;
      case 4:
        return MedicationForm.drops;
      case 5:
        return MedicationForm.inhaler;
      default:
        return MedicationForm.tablet;
    }
  }

  @override
  void write(BinaryWriter writer, MedicationForm obj) {
    switch (obj) {
      case MedicationForm.tablet:
        writer.writeByte(0);
        break;
      case MedicationForm.syrup:
        writer.writeByte(1);
        break;
      case MedicationForm.injection:
        writer.writeByte(2);
        break;
      case MedicationForm.cream:
        writer.writeByte(3);
        break;
      case MedicationForm.drops:
        writer.writeByte(4);
        break;
      case MedicationForm.inhaler:
        writer.writeByte(5);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MedicationFormAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class DoseUnitAdapter extends TypeAdapter<DoseUnit> {
  @override
  final int typeId = 1;

  @override
  DoseUnit read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return DoseUnit.mg;
      case 1:
        return DoseUnit.ml;
      case 2:
        return DoseUnit.unit;
      case 3:
        return DoseUnit.tablet;
      default:
        return DoseUnit.mg;
    }
  }

  @override
  void write(BinaryWriter writer, DoseUnit obj) {
    switch (obj) {
      case DoseUnit.mg:
        writer.writeByte(0);
        break;
      case DoseUnit.ml:
        writer.writeByte(1);
        break;
      case DoseUnit.unit:
        writer.writeByte(2);
        break;
      case DoseUnit.tablet:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DoseUnitAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ScheduleTypeAdapter extends TypeAdapter<ScheduleType> {
  @override
  final int typeId = 6;

  @override
  ScheduleType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ScheduleType.daily;
      case 1:
        return ScheduleType.weekly;
      case 2:
        return ScheduleType.interval;
      case 3:
        return ScheduleType.monthly;
      default:
        return ScheduleType.daily;
    }
  }

  @override
  void write(BinaryWriter writer, ScheduleType obj) {
    switch (obj) {
      case ScheduleType.daily:
        writer.writeByte(0);
        break;
      case ScheduleType.weekly:
        writer.writeByte(1);
        break;
      case ScheduleType.interval:
        writer.writeByte(2);
        break;
      case ScheduleType.monthly:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScheduleTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
