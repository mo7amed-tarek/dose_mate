import 'package:hive/hive.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';

class UserSettingsReader {
  static UserSettingsModel get settings {
    try {
      final box = Hive.box<UserSettingsModel>(HiveBoxes.userSettings.name);
      return box.get('settings') ?? const UserSettingsModel();
    } catch (_) {
      return const UserSettingsModel();
    }
  }

  static bool get notificationsEnabled => settings.notificationsEnabled;

  static bool get isElderlyModeEnabled => settings.isElderlyModeEnabled;

  static List<EmergencyContact> get enabledEmergencyContacts {
    try {
      final box = Hive.box<EmergencyContact>(HiveBoxes.emergencyContacts.name);
      return box.values.where((c) => c.isEnabled).toList();
    } catch (_) {
      return [];
    }
  }
}
