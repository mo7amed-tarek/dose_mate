import 'package:hive/hive.dart';

enum HiveBoxes { medications, doseLogs, userSettings, emergencyContacts, vitalsLogs }

extension HiveBoxExtension on HiveBoxes {
  String get name {
    switch (this) {
      case HiveBoxes.medications: return 'medications';
      case HiveBoxes.doseLogs: return 'dose_logs';
      case HiveBoxes.userSettings: return 'user_settings';
      case HiveBoxes.emergencyContacts: return 'emergency_contacts';
      case HiveBoxes.vitalsLogs: return 'vitals_logs';
    }
  }
  Future<Box<T>> open<T>() => Hive.openBox<T>(name);
  Box<T> get<T>() => Hive.box<T>(name);
}
