import 'package:hive/hive.dart';

class UserSettingsModel {
  final String userName;
  final String? email;
  final bool hasSeenOnboarding;
  final bool isElderlyModeEnabled;
  final bool notificationsEnabled;
  final List<EmergencyContact> emergencyContacts;
  final String notificationMethod;

  const UserSettingsModel({
    this.userName = 'المستخدم',
    this.email,
    this.hasSeenOnboarding = false,
    this.isElderlyModeEnabled = false,
    this.notificationsEnabled = true,
    this.emergencyContacts = const [],
    this.notificationMethod = 'whatsapp',
  });

  UserSettingsModel copyWith({
    String? userName,
    String? email,
    bool? hasSeenOnboarding,
    bool? isElderlyModeEnabled,
    bool? notificationsEnabled,
    List<EmergencyContact>? emergencyContacts,
    String? notificationMethod,
  }) {
    return UserSettingsModel(
      userName: userName ?? this.userName,
      email: email ?? this.email,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      isElderlyModeEnabled: isElderlyModeEnabled ?? this.isElderlyModeEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
      notificationMethod: notificationMethod ?? this.notificationMethod,
    );
  }
}

class EmergencyContact {
  final String name;
  final String phone;
  final String relation;
  final bool isEnabled;
  final String? email;

  const EmergencyContact({
    required this.name,
    required this.phone,
    required this.relation,
    this.isEnabled = true,
    this.email,
  });

  EmergencyContact copyWith({
    String? name,
    String? phone,
    String? relation,
    bool? isEnabled,
    String? email,
  }) {
    return EmergencyContact(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relation: relation ?? this.relation,
      isEnabled: isEnabled ?? this.isEnabled,
      email: email ?? this.email,
    );
  }
}

/// A manual, migration-safe Hive adapter for UserSettingsModel.
class UserSettingsModelAdapter extends TypeAdapter<UserSettingsModel> {
  @override
  final int typeId = 10;

  @override
  UserSettingsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserSettingsModel(
      userName: fields[0] as String? ?? 'المستخدم',
      email: fields[1] as String?,
      hasSeenOnboarding: fields[2] as bool? ?? false,
      isElderlyModeEnabled: fields[3] as bool? ?? false,
      notificationsEnabled: fields[4] as bool? ?? true,
      emergencyContacts: (fields[5] as List?)?.cast<EmergencyContact>() ?? const [],
      notificationMethod: fields[6] as String? ?? 'whatsapp',
    );
  }

  @override
  void write(BinaryWriter writer, UserSettingsModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.userName)
      ..writeByte(1)
      ..write(obj.email)
      ..writeByte(2)
      ..write(obj.hasSeenOnboarding)
      ..writeByte(3)
      ..write(obj.isElderlyModeEnabled)
      ..writeByte(4)
      ..write(obj.notificationsEnabled)
      ..writeByte(5)
      ..write(obj.emergencyContacts)
      ..writeByte(6)
      ..write(obj.notificationMethod);
  }
}

/// A manual, migration-safe Hive adapter for EmergencyContact.
class EmergencyContactAdapter extends TypeAdapter<EmergencyContact> {
  @override
  final int typeId = 11;

  @override
  EmergencyContact read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return EmergencyContact(
      name: fields[0] as String? ?? '',
      phone: fields[1] as String? ?? '',
      relation: fields[2] as String? ?? '',
      isEnabled: fields[3] as bool? ?? true,
      email: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, EmergencyContact obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.phone)
      ..writeByte(2)
      ..write(obj.relation)
      ..writeByte(3)
      ..write(obj.isEnabled)
      ..writeByte(4)
      ..write(obj.email);
  }
}

