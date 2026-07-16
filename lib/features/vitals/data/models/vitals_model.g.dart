// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vitals_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class VitalsModelAdapter extends TypeAdapter<VitalsModel> {
  @override
  final int typeId = 21;

  @override
  VitalsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return VitalsModel(
      id: fields[0] as String?,
      type: fields[1] as VitalType,
      value1: fields[2] as double,
      value2: fields[3] as double?,
      timestamp: fields[4] as DateTime,
      notes: fields[5] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, VitalsModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.value1)
      ..writeByte(3)
      ..write(obj.value2)
      ..writeByte(4)
      ..write(obj.timestamp)
      ..writeByte(5)
      ..write(obj.notes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VitalsModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class VitalTypeAdapter extends TypeAdapter<VitalType> {
  @override
  final int typeId = 20;

  @override
  VitalType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return VitalType.bloodPressure;
      case 1:
        return VitalType.bloodSugar;
      case 2:
        return VitalType.heartRate;
      case 3:
        return VitalType.weight;
      default:
        return VitalType.bloodPressure;
    }
  }

  @override
  void write(BinaryWriter writer, VitalType obj) {
    switch (obj) {
      case VitalType.bloodPressure:
        writer.writeByte(0);
        break;
      case VitalType.bloodSugar:
        writer.writeByte(1);
        break;
      case VitalType.heartRate:
        writer.writeByte(2);
        break;
      case VitalType.weight:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VitalTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
