import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/di/injection_container.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:dose_mate/core/services/fcm_notification_service.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/vitals/data/models/vitals_model.dart';
import 'firebase_options.dart';
import 'app.dart';

/// Top-level background FCM message handler.
/// Must be a top-level function (not a class method) and annotated with @pragma.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Show a local notification when a data/notification message arrives
  // while the app is in the background or terminated.
  await _showFcmLocalNotification(message);
}

/// Shows a local heads-up notification for an incoming FCM message.
Future<void> _showFcmLocalNotification(RemoteMessage message) async {
  const channel = AndroidNotificationChannel(
    'fcm_emergency_channel',
    'تنبيهات الطوارئ',
    description: 'إشعارات تنبيه الأقارب عند نسيان الدواء',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  final notification = message.notification;
  final title = notification?.title ?? message.data['title'] ?? 'DoseMate';
  final body  = notification?.body  ?? message.data['body']  ?? '';

  await plugin.show(
    message.hashCode,
    title,
    body,
    NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Register the top-level background FCM message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Handle FCM messages that arrive while the app is in the FOREGROUND
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    _showFcmLocalNotification(message);
  });

  await initializeDateFormatting('ar', null);

  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  await Hive.initFlutter();

  await initDependencies();

  final userSettingsBox = HiveBoxes.userSettings.get<UserSettingsModel>();
  if (userSettingsBox.isEmpty) {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    await userSettingsBox.put(
      'settings',
      UserSettingsModel(
        userName: firebaseUser?.displayName ?? 'المستخدم',
        email: firebaseUser?.email,
        hasSeenOnboarding: false,
        isElderlyModeEnabled: false,
      ),
    );
  }

  await NotificationService.init(navKey: navigatorKey);

  // Initialize FCM: request permissions, get device token, and save it to Firestore
  // so emergency contacts can receive push notifications.
  await sl<FcmNotificationService>().init();

  final settings = userSettingsBox.get('settings');
  final bool hasSeenOnboarding = settings?.hasSeenOnboarding ?? false;

  String initialRoute = '/onboarding';
  if (hasSeenOnboarding) {
    final currentUser = FirebaseAuth.instance.currentUser;
    initialRoute = currentUser != null ? '/app_layout' : '/login';
  }

  runApp(DoseMateApp(initialRoute: initialRoute));
}

@pragma('vm:entry-point')
Future<void> rescheduleOnBoot() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await initializeDateFormatting('ar', null);
  } catch (_) {}

  await Hive.initFlutter();

  void safeRegister(TypeAdapter adapter) {
    try {
      Hive.registerAdapter(adapter);
    } catch (_) {}
  }

  safeRegister(MedicationFormAdapter());
  safeRegister(DoseUnitAdapter());
  safeRegister(DoseTimeAdapter());
  safeRegister(MedicationModelAdapter());
  safeRegister(ScheduleTypeAdapter());
  safeRegister(DoseStatusAdapter());
  safeRegister(DoseLogModelAdapter());
  safeRegister(UserSettingsModelAdapter());
  safeRegister(EmergencyContactAdapter());
  safeRegister(VitalTypeAdapter());
  safeRegister(VitalsModelAdapter());

  await HiveBoxes.medications.open<MedicationModel>();
  await HiveBoxes.userSettings.open<UserSettingsModel>();
  await HiveBoxes.emergencyContacts.open<EmergencyContact>();

  await NotificationService.init(navKey: null);
  await NotificationService.rescheduleAllMedications();
}
