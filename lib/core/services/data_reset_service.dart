import 'package:hive/hive.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/vitals/data/models/vitals_model.dart';

class DataResetService {
  static Future<void> clearAllUserData() async {
    await NotificationService.cancelAllNotifications();

    await Hive.box<MedicationModel>(HiveBoxes.medications.name).clear();
    await Hive.box<DoseLogModel>(HiveBoxes.doseLogs.name).clear();
    await Hive.box<EmergencyContact>(HiveBoxes.emergencyContacts.name).clear();
    await Hive.box<VitalsModel>(HiveBoxes.vitalsLogs.name).clear();
    await Hive.box<UserSettingsModel>(HiveBoxes.userSettings.name).clear();
  }
}
